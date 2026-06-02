class CreateMicrosoftBots < ActiveRecord::Migration[7.2]
  def change
    create_table :microsoft_bots do |t|
      t.string :product_scope, null: false
      t.string :name, null: false
      t.string :aad_object_id, null: false
      t.string :client_id, null: false
      t.string :client_secret, null: false
      
      t.timestamps
    end
  end
end
