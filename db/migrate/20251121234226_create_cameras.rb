class CreateCameras < ActiveRecord::Migration[8.0]
  def change
    create_table :cameras do |t|
      t.string :manufacturer
      t.string :model
      t.string :variant
      t.string :soc
      t.string :image_sensor
      t.string :wireless_module
      t.boolean :ethernet
      t.boolean :secure_boot
      t.boolean :cloner_mode
      t.text :description
      t.text :installation
      t.string :firmware_link

      t.timestamps
    end
  end
end
