class CreateMicrosoftUsers < ActiveRecord::Migration[7.2]
  def change
    create_table :microsoft_users do |t|
      t.references :microsoft_tenant, null: false, foreign_key: true
      t.string :aad_object_id, null: false
      t.string :name, null: false
      t.string :email, null: false
      t.string :personal_scope, null: false
      t.string :team_scope, null: false
      t.string :conversation_id
      t.string :service_url
      t.string :member_id
      
      t.timestamps
    end
  end
end
