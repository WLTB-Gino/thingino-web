class ModuleDiagram < ApplicationRecord
  belongs_to :camera, optional: true
  has_one_attached :image

  validates :title, presence: true

  # Returns pinpoints as array, never nil
  def pinpoints
    super || []
  end
end
