class Camera < ApplicationRecord
  WIRELESS_MODULE_SEPARATOR = "+"

  has_many :module_diagrams, dependent: :destroy
  has_many :firmware_builds, dependent: :destroy

  has_one_attached :image

  enum :review_status, { confirmed: 0, pending_review: 1 }, default: :confirmed

  scope :publicly_visible, -> { confirmed }

  def self.wireless_module_tokens(value)
    value.to_s.split(WIRELESS_MODULE_SEPARATOR).map(&:strip).reject(&:blank?).uniq
  end

  def self.distinct_wireless_module_tokens(scope = publicly_visible)
    scope.where.not(wireless_module: [ nil, "" ])
      .pluck(:wireless_module)
      .flat_map { |value| wireless_module_tokens(value) }
      .uniq
      .sort
  end

  def full_name
    [ manufacturer, model, variant ].delete_if(&:blank?).join(" ")
  end

  def hardware
    [ soc, image_sensor, wireless_module ].delete_if(&:blank?).join(", ")
  end

  def css
    text = []
    text.push "ethernet" if ethernet
    text.push "secureboot" if secure_boot
    text.push "cloner" if cloner_mode
    text.join(" ")
  end

  def firmware_url
    "https://github.com/themactep/thingino-firmware/releases/latest/download/#{firmware_link}"
  end
end
