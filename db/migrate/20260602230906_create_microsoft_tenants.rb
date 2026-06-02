class CreateMicrosoftTenants < ActiveRecord::Migration[7.2]
  def change
    create_table :microsoft_tenants do |t|
      t.string :tenant_id, null: false
      t.string :bot_id
      
      t.timestamps
    end
  end
end
