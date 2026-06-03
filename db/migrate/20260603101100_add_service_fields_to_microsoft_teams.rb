class AddServiceFieldsToMicrosoftTeams < ActiveRecord::Migration[7.2]
  def change
    add_column :microsoft_teams, :service_url, :string
    add_column :microsoft_teams, :source_id, :string
  end
end
