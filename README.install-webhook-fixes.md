# Teams Installation Webhook Fixes

This branch fixes install lifecycle handling for a Rails-based Microsoft Teams bot integration that does not use the Bot SDK / M365 Agent Framework.

## Branch

- `fix/teams-installation-events`

## Summary of Changes

1. Controller now parses the request body as the source of truth for activity payload fields.
2. Controller now stores `teams_action` from payload (`add` / `remove`) instead of Rails route `action`.
3. Controller now enqueues a sanitized payload object to Sidekiq instead of route-influenced params.
4. Job now treats install events as:
   - `installationUpdate` + `action=add`
   - fallback `conversationUpdate` where bot is present in `membersAdded`
5. Job now ignores uninstall events for welcome behavior:
   - `installationUpdate` + `action=remove`
   - fallback `conversationUpdate` where bot is present in `membersRemoved`
6. Job now safely handles missing nested keys and missing bot configuration.
7. Job now avoids personal install persistence failures by setting fallback values for required user fields (`name`, `email`, `team_scope`).
8. Added missing database columns used by runtime code for webhook auditing and team metadata.

## Files Changed

- `app/controllers/microsoft/bot_controller.rb`
  - Parse payload from request body.
  - Persist webhook metadata from payload fields.
  - Return `400 Bad Request` for malformed JSON.
- `app/jobs/handle_microsoft_teams_webhook_job.rb`
  - Add action-aware install/uninstall detection.
  - Add fallback handling for `conversationUpdate` bot add/remove membership signals.
  - Add scope detection and null-safe extraction.
  - Add fallback user profile values to satisfy current schema constraints.
- `db/migrate/20260603101000_add_fields_to_microsoft_teams_bot_webhooks.rb`
  - Add columns: `payload`, `aad_object_id`, `tenant_id`, `webhook_type`, `teams_action`, `activity_id`.
  - Add indexes for `activity_id`, `webhook_type`, `tenant_id`.
- `db/migrate/20260603101100_add_service_fields_to_microsoft_teams.rb`
  - Add columns: `service_url`, `source_id`.

## Why These Changes Were Needed

- Install action was previously derived from Rails route params, which can mask Teams activity action values.
- Runtime writes referenced columns that were not present in migration-defined schema.
- Personal install upserts did not provide values for non-null user columns in the existing schema.
- Install and uninstall lifecycle events were not clearly differentiated.

## Validation Checklist

1. Run migrations:

```bash
bundle exec rails db:migrate
```

2. Confirm app install in personal scope produces webhook row with:
   - `webhook_type=installationUpdate` (or compatible `conversationUpdate`)
   - `teams_action=add` when applicable

3. Confirm app install in team scope persists:
   - `microsoft_teams.service_url`
   - `microsoft_teams.source_id`

4. Confirm uninstall event does not trigger welcome notification.

5. Confirm malformed JSON returns HTTP 400 from the webhook endpoint.

## Important Operational Note

This branch does not add Bot Framework JWT validation yet. For production, request authentication should be implemented for `/microsoft/bot` callbacks.