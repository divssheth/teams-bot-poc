class CreateMicrosoftTeamsBotWebhooks < ActiveRecord::Migration[7.2]
  def change
    create_table :microsoft_teams_bot_webhooks do |t|
      t.timestamps
    end
  end
end
