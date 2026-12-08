namespace :firmware do
  desc "Sync per-branch firmware download links from GitHub releases"
  task sync_builds: :environment do
    summary = FirmwareBuildsSync.new.call

    summary.each do |branch, info|
      if info[:error]
        puts "#{branch}: ERROR #{info[:error]}"
      elsif info[:tag]
        puts "#{branch}: #{info[:built]} camera links from #{info[:tag]}"
      else
        puts "#{branch}: no complete release found"
      end
    end
  end
end
