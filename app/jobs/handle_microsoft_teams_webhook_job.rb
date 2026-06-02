# frozen_string_literal: true

class HandleMicrosoftTeamsWebhookJob
  include Sidekiq::Job

  def perform(payload)
    return unless ["conversationUpdate", "installationUpdate"].include?(payload["type"])

    @dx360_bot = MicrosoftBot.find_by(product_scope: "dx360")

    if payload["conversation"]["isGroup"]
      handle_team_installation(payload)
    else
      handle_individual_installation(payload)
    end
  end

  private



  def handle_individual_installation(payload)
    return if payload["conversation"]["tenantId"].blank?
    return if payload["from"]["aadObjectId"].blank?

    microsoft_tenant = MicrosoftTenant.find_or_create_by!(tenant_id: payload["conversation"]["tenantId"])

    microsoft_user = MicrosoftUser.fake_upsert!(
      {
        aad_object_id: payload["from"]["aadObjectId"],
        microsoft_tenant_id: microsoft_tenant.id,
      },
      {
        conversation_id: payload["conversation"]["id"],
        service_url: payload["serviceUrl"],
        member_id: payload["from"]["id"],
        personal_scope: true,
      },
    )

    Notify::WelcomeToBot::MsTeams.new(microsoft_user).run
  end

  def handle_team_installation(payload)
    return if payload["conversation"]["tenantId"].blank?

    microsoft_tenant = MicrosoftTenant.fake_upsert!(
      { tenant_id: payload["conversation"]["tenantId"] },
      { bot_id: payload["recipient"]["id"] },
    )

    return unless payload.dig("channelData", "team", "aadGroupId")

    microsoft_team = MicrosoftTeam.find_or_initialize_by(
      microsoft_tenant_id: microsoft_tenant.id,
      aad_object_id: payload["channelData"]["team"]["aadGroupId"],
      microsoft_bot_id: @dx360_bot.id,
    )

    microsoft_team.update!(
      name: webhook.payload["channelData"]["team"]["name"],
      service_url: webhook.payload["serviceUrl"],
      conversation_id: webhook.payload["conversation"]["id"],
      source_id: webhook.payload["channelData"]["team"]["id"],
    )

    ImportMicrosoftTeamsGroupRosterJob.perform_async(microsoft_team.id, @dx360_bot.id)
  end
end
