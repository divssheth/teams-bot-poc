# frozen_string_literal: true

require "http"

module Microsoft
  class BotClient
    BOT_SCOPE = "https://api.botframework.com/.default"

    def initialize(microsoft_bot)
      @microsoft_bot = microsoft_bot
    end

    def reset_access_token
      bot_auth_url = Microsoft::BotAuthUrl.call

      response = HTTP.headers("Content-Type" => "application/x-www-form-urlencoded")
        .post(bot_auth_url, form: {
          grant_type: "client_credentials",
          client_id: @microsoft_bot.client_id,
          client_secret: @microsoft_bot.client_secret,
          scope: BOT_SCOPE,
        })

      if response.status.success?
        @microsoft_bot.update!(access_token: JSON.parse(response.to_str)["access_token"])
      else
        raise "Failed to reset access token: #{response.to_str}"
      end
    end

    # This needs the TeamMember.Read.Group permission which is a Resource-specific consent (RSC)
    # https://learn.microsoft.com/en-us/microsoftteams/platform/graph-api/rsc/resource-specific-consent
    # API doc for endpoint
    # https://learn.microsoft.com/en-us/microsoftteams/platform/bots/how-to/get-teams-context?tabs=json
    def fetch_members(microsoft_team, continuation_token = nil)
      reset_access_token

      query_string = "?pageSize=500"
      query_string += "&continuationToken=#{continuation_token}" if continuation_token

      service_url = microsoft_team.service_url.presence || "https://smba.trafficmanager.net/amer/" # default the service url

      HTTP
        .auth("Bearer #{@microsoft_bot.access_token}")
        .headers("Content-Type" => "application/x-www-form-urlencoded")
        .get("#{service_url}/v3/conversations/#{microsoft_team.conversation_id}/pagedmembers#{query_string}")
    end

    def create_conversation_with_member(microsoft_user, microsoft_tenant)
      reset_access_token

      body = {
        "bot" => {
          "id" => microsoft_tenant.bot_id,
        },
        "members" => [
          {
            "id" => microsoft_user.member_id,
          },
        ],
        "channelData" => {
          "tenant" => {
            "id" => microsoft_tenant.tenant_id,
          },
        },
      }

      service_url = microsoft_user.service_url.presence || "https://smba.trafficmanager.net/amer/" # default the service url

      HTTP
        .auth("Bearer #{@microsoft_bot.access_token}")
        .headers("Content-Type" => "application/x-www-form-urlencoded")
        .post("#{service_url}/v3/conversations", body: body.to_json)
    end

    def notify_user(microsoft_user, opts, retry_number = 0)
      if microsoft_user.conversation_id.nil?
        conversation_response = create_conversation_with_member(microsoft_user, microsoft_user.microsoft_tenant)
        microsoft_user.update(conversation_id: conversation_response.parse["id"])
      end

      service_url = microsoft_user.service_url.presence || "https://smba.trafficmanager.net/amer/" # default the service url

      response = HTTP.auth("Bearer #{@microsoft_bot.access_token}").headers("Content-Type" => "application/x-www-form-urlencoded").post(
        "#{service_url}/v3/conversations/#{microsoft_user.conversation_id}/activities",
        body: opts.to_json,
      )

      if response.status.success?
        response
      else
        error_message = response.parse

        raise "Failed to notify user: #{error_message} for aad_object_id #{microsoft_user.aad_object_id}."
      end
    end

    def notify_group(microsoft_team, opts, retry_number = 0)
      service_url = microsoft_team.service_url.presence || "https://smba.trafficmanager.net/amer/" # default the service url

      response = HTTP.auth("Bearer #{@microsoft_bot.access_token}").headers("Content-Type" => "application/x-www-form-urlencoded").post(
        "#{service_url}/v3/conversations/#{microsoft_team.conversation_id}/activities",
        body: opts.to_json,
      )

      if response.status.success?
        response
      else
        error_message = response.parse

        raise MicrosoftError::NotificationUnsuccessful, "#{error_message} for microsoft_team aad_object_id #{microsoft_team.aad_object_id}"
      end
    end
  end
end
