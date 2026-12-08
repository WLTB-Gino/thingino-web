class CreateModuleDiagrams < ActiveRecord::Migration[8.1]
  def change
    create_table :module_diagrams do |t|
      t.references :camera, null: true, foreign_key: true
      t.string :title
      t.text :description
      t.json :pinpoints

      t.timestamps
    end
  end
end
