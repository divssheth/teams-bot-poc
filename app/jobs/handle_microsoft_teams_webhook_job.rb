# frozen_string_literal: true

class HandleMicrosoftTeamsWebhookJob
  include Sidekiq::Job

  def perform(payload)
    payload = payload.deep_stringify_keys
    return unless install_event?(payload)

    @dx360_bot = MicrosoftBot.find_by(product_scope: "dx360")
    return if @dx360_bot.blank?

    return if uninstall_event?(payload)

    if team_scope?(payload)
      handle_team_installation(payload)
    else
      handle_individual_installation(payload)
    end
  end

  private

  def handle_individual_installation(payload)
    tenant_id = payload.dig("conversation", "tenantId") || payload.dig("channelData", "tenant", "id")
    aad_object_id = payload.dig("from", "aadObjectId")
    return if tenant_id.blank?
    return if aad_object_id.blank?

    microsoft_tenant = MicrosoftTenant.find_or_create_by!(tenant_id: tenant_id)

    fallback_name = payload.dig("from", "name").presence || "Unknown Teams User"
    fallback_email = payload.dig("from", "userPrincipalName").presence || "#{aad_object_id}@unknown.local"

    microsoft_user = MicrosoftUser.fake_upsert!(
      {
        aad_object_id: aad_object_id,
        microsoft_tenant_id: microsoft_tenant.id,
      },
      {
        name: fallback_name,
        email: fallback_email,
        conversation_id: payload["conversation"]["id"],
        service_url: payload["serviceUrl"],
        member_id: payload["from"]["id"],
        personal_scope: "personal",
        team_scope: "none",
      },
    )

    return if microsoft_user.service_url.blank? || microsoft_user.conversation_id.blank?

    Microsoft::BotClient.new(@dx360_bot).notify_user(microsoft_user, {
      type: "message",
      text: "Welcome to the bot! You can now start using the bot to get information about your account.",
    })
  end

  def handle_team_installation(payload)
    tenant_id = payload.dig("conversation", "tenantId") || payload.dig("channelData", "tenant", "id")
    return if tenant_id.blank?

    microsoft_tenant = MicrosoftTenant.fake_upsert!(
      { tenant_id: tenant_id },
      { bot_id: payload["recipient"]["id"] },
    )

    team_aad_group_id = payload.dig("channelData", "team", "aadGroupId")
    return if team_aad_group_id.blank?

    microsoft_team = MicrosoftTeam.find_or_initialize_by(
      microsoft_tenant_id: microsoft_tenant.id,
      aad_object_id: team_aad_group_id,
      microsoft_bot_id: @dx360_bot.id,
    )

    microsoft_team.update!(
      name: payload.dig("channelData", "team", "name").presence || "Unknown Team",
      service_url: payload["serviceUrl"],
      conversation_id: payload["conversation"]["id"],
      source_id: payload["channelData"]["team"]["id"],
    )

    return if microsoft_team.service_url.blank? || microsoft_team.conversation_id.blank?

    Microsoft::BotClient.new(@dx360_bot).notify_team(microsoft_team, {
      type: "message",
      text: "Welcome to the bot! You can now start using the bot to get information about your account.",
    })
  end

  def install_event?(payload)
    case payload["type"]
    when "installationUpdate"
      payload["action"] == "add"
    when "conversationUpdate"
      bot_added_to_conversation?(payload)
    else
      false
    end
  end

  def uninstall_event?(payload)
    case payload["type"]
    when "installationUpdate"
      payload["action"] == "remove"
    when "conversationUpdate"
      bot_removed_from_conversation?(payload)
    else
      false
    end
  end

  def team_scope?(payload)
    payload.dig("conversation", "isGroup") || payload.dig("channelData", "team", "aadGroupId").present?
  end

  def bot_added_to_conversation?(payload)
    recipient_id = payload.dig("recipient", "id")
    members_added = Array(payload["membersAdded"])
    members_added.any? { |member| member["id"] == recipient_id }
  end

  def bot_removed_from_conversation?(payload)
    recipient_id = payload.dig("recipient", "id")
    members_removed = Array(payload["membersRemoved"])
    members_removed.any? { |member| member["id"] == recipient_id }
  end
end
