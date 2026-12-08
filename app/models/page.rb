class Page < ApplicationRecord
  belongs_to :category

  before_validation :normalize_slug

  # assign a default category if none is set
  before_validation :set_default_category, on: :create

  validates :title, presence: true
  validates :content, presence: true
  validates :slug, presence: true, uniqueness: { case_sensitive: false }

  def set_default_category
    Category.find_or_create_by(name: 'General') unless Category.exists?(name: 'General')
    self.category ||= Category.find_by(name: 'General')
  end

  def to_param
    slug
  end

  private
    def normalize_slug
      base = slug.presence || title
      self.slug = base.to_s.parameterize
    end
end
