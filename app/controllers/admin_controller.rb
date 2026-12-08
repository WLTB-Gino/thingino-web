class AdminController < ApplicationController
  before_action :authenticate_admin!, unless: :development_mode?
  before_action :set_admin_navigation

  private
    def development_mode?
      Rails.env.development?
    end

    # Shared counts for the admin chrome (sidebar badge, dashboard stats).
    def set_admin_navigation
      @pending_review_count = Camera.pending_review.count
    end
end
