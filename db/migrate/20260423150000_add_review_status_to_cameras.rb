class AddReviewStatusToCameras < ActiveRecord::Migration[8.0]
  def change
    add_column :cameras, :review_status, :integer, null: false, default: 0
    add_index :cameras, :review_status
  end
end
