# frozen_string_literal: true

class Microsoft::BotController < ApplicationController
  skip_forgery_protection

  def bot
    payload = webhook_payload
    create_webhook_event(payload)

    HandleMicrosoftTeamsWebhookJob.perform_async(payload)

    head(:ok)
  rescue JSON::ParserError
    head(:bad_request)
  end

  private

  def webhook_payload
    body = request.request_parameters
    body = JSON.parse(request.raw_post) if body.blank?
    body.deep_stringify_keys
  end

  def create_webhook_event(payload)
    MicrosoftTeamsBotWebhook.create!(
      payload: payload,
      aad_object_id: payload.dig("from", "aadObjectId"),
      tenant_id: payload.dig("channelData", "tenant", "id") || payload.dig("conversation", "tenantId"),
      webhook_type: payload["type"],
      teams_action: payload["action"],
      activity_id: payload["id"],
    )
  end
end
