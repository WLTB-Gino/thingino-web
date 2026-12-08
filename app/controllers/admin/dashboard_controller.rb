class Admin
  class DashboardController < AdminController
    def show
      @total_cameras = Camera.count
      @confirmed_cameras = Camera.confirmed.count
      @pages_count = Page.count
      @diagrams_count = ModuleDiagram.count
      @firmware_builds_count = FirmwareBuild.count
      @firmware_branches_count = FirmwareBuild.distinct.count(:branch)

      @pending_review_cameras = Camera.pending_review.with_attached_image.order(updated_at: :desc).limit(8)
      @recent_cameras = Camera.with_attached_image.order(updated_at: :desc).limit(8)
    end
  end
end
