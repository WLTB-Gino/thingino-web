class SocModel < ApplicationRecord
  validates :soc_family, :soc_model, presence: true

  def display_name
    "#{soc_family} #{soc_model}"
  end
end
