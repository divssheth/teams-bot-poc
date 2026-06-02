class CreateMicrosoftTeams < ActiveRecord::Migration[7.2]
  def change
    create_table :microsoft_teams do |t|
      t.references :microsoft_tenant, null: false, foreign_key: true
      t.string :name, null: false
      t.string :aad_object_id, null: false
      t.string :conversation_id
      t.references :microsoft_bot, null: true, foreign_key: true
      
      t.timestamps
    end
  end
end
