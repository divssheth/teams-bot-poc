# frozen_string_literal: true

module Microsoft
  class BotAuthUrl
    class << self
      def call
        tenant_id = ENV["MICROSOFT_BOT_TENANT_ID"].presence || "botframework.com"

        "https://login.microsoftonline.com/#{tenant_id}/oauth2/v2.0/token"
      end
    end
  end
end
