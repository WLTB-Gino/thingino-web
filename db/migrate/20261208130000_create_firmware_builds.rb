class CreateFirmwareBuilds < ActiveRecord::Migration[8.1]
  def change
    create_table :firmware_builds do |t|
      t.references :camera, null: false, foreign_key: true
      t.string :branch, null: false
      t.string :release_tag, null: false
      t.string :asset_name, null: false
      t.string :download_url, null: false
      t.string :channel
      t.datetime :released_at
      t.timestamps
    end

    add_index :firmware_builds, [ :camera_id, :branch ], unique: true
    add_index :firmware_builds, :branch
  end
end
