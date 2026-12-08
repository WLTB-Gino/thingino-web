class FirmwareBuild < ApplicationRecord
  # Branches that publish firmware builds, in display order. `tag_prefix`
  # identifies the branch's release tags on GitHub; `channel` is shown in the UI.
  BRANCHES = {
    "ciao"   => { label: "Ciao",   channel: "Stable",      tag_prefix: "firmware-" },
    "master" => { label: "Master", channel: "Development", tag_prefix: "master-" },
    "aperto" => { label: "Aperto", channel: "Development", tag_prefix: "aperto-" },
    "piuma"  => { label: "Piuma",  channel: "Development", tag_prefix: "piuma-" }
  }.freeze

  belongs_to :camera

  validates :branch, :release_tag, :asset_name, :download_url, presence: true
  validates :branch, uniqueness: { scope: :camera_id }
  validates :download_url, format: { with: %r{\Ahttps?://\S+\z}i, message: "must be an http(s) URL" }

  scope :ordered, -> { in_order_of(:branch, BRANCHES.keys) }

  def self.branch_config(branch)
    BRANCHES[branch.to_s] || { label: branch.to_s.titleize, channel: nil, tag_prefix: nil }
  end

  def branch_label
    self.class.branch_config(branch)[:label]
  end

  def channel
    self.class.branch_config(branch)[:channel]
  end

  def stable?
    channel == "Stable"
  end
end
