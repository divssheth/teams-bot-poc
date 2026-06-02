# frozen_string_literal: true

class Microsoft::BotController < ApplicationController
  skip_forgery_protection

  def bot
    create_webhook_event

    HandleMicrosoftTeamsWebhookJob.perform_async(params.to_unsafe_h.to_h.deep_stringify_keys)

    head(:ok)
  end

  private

  def create_webhook_event
    MicrosoftTeamsBotWebhook.create!(
      payload: params.to_unsafe_h,
      aad_object_id: params.to_unsafe_h.dig("from", "aadObjectId"),
      tenant_id: params.to_unsafe_h.dig("channelData", "tenant", "id"),
      webhook_type: params[:type],
      action: params[:action],
    )
  end
end
