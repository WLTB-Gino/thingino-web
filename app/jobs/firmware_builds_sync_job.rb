class FirmwareBuildsSyncJob < ApplicationJob
  queue_as :default

  def perform
    FirmwareBuildsSync.new.call
  end
end
