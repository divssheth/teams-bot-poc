class AddFieldsToMicrosoftTeamsBotWebhooks < ActiveRecord::Migration[7.2]
  def change
    add_column :microsoft_teams_bot_webhooks, :payload, :json, null: false, default: {}
    add_column :microsoft_teams_bot_webhooks, :aad_object_id, :string
    add_column :microsoft_teams_bot_webhooks, :tenant_id, :string
    add_column :microsoft_teams_bot_webhooks, :webhook_type, :string
    add_column :microsoft_teams_bot_webhooks, :teams_action, :string
    add_column :microsoft_teams_bot_webhooks, :activity_id, :string

    add_index :microsoft_teams_bot_webhooks, :activity_id
    add_index :microsoft_teams_bot_webhooks, :webhook_type
    add_index :microsoft_teams_bot_webhooks, :tenant_id
  end
end
