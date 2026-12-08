require "json"
require "net/http"

# Resolves, for every camera, which firmware branches have published a build
# for it. Branch builds are identified from the latest complete GitHub release
# for each branch (a release is "complete" once it carries fleet-index.json and
# at least one firmware .bin). Results are cached in the firmware_builds table.
class FirmwareBuildsSync
  REPO = "themactep/thingino-firmware"
  RELEASES_DOWNLOAD_BASE = "https://github.com/#{REPO}/releases/download".freeze
  TAGS_API = "https://api.github.com/repos/#{REPO}/tags?per_page=100".freeze
  RELEASE_API = "https://api.github.com/repos/#{REPO}/releases/tags/%s".freeze
  COMPLETE_MARKER = "fleet-index.json".freeze
  USER_AGENT = "Thingino-WWW-FirmwareSync".freeze

  class HttpError < StandardError
    attr_reader :code

    def initialize(url, code)
      @code = code.to_s
      super("GET #{url} failed with HTTP #{@code}")
    end
  end

  def initialize(http: HttpClient.new)
    @http = http
  end

  # Returns { "branch" => { tag:, built:, error: } }.
  def call
    begin
      tags = Array(@http.get_json(TAGS_API))
    rescue StandardError => e
      # Without the tag list nothing can be resolved; keep cached rows intact.
      return FirmwareBuild::BRANCHES.keys.index_with { { tag: nil, built: 0, error: e.message } }
    end

    FirmwareBuild::BRANCHES.each_with_object({}) do |(branch, config), summary|
      begin
        release = latest_complete_release(config, tags)
      rescue StandardError => e
        # Keep existing rows on transport/API errors rather than wiping them.
        summary[branch] = { tag: nil, built: 0, error: e.message }
        next
      end

      if release
        summary[branch] = { tag: release["tag_name"], built: sync_branch(branch, release), error: nil }
      else
        FirmwareBuild.where(branch: branch).delete_all
        summary[branch] = { tag: nil, built: 0, error: nil }
      end
    end
  end

  private
    def latest_complete_release(config, tags)
      prefix = config[:tag_prefix].to_s
      return nil if prefix.blank?

      names = Array(tags).map { |tag| tag.is_a?(Hash) ? tag["name"] : tag }.compact
      names.select { |name| name.start_with?(prefix) }.sort.reverse.each do |tag|
        begin
          release = @http.get_json(format(RELEASE_API, tag))
        rescue HttpError => e
          raise unless e.code == "404"
          next
        end

        return release if release.is_a?(Hash) && complete_release?(release)
      end

      nil
    end

    def complete_release?(release)
      names = Array(release["assets"]).map { |asset| asset["name"].to_s }
      names.include?(COMPLETE_MARKER) && names.any? { |name| firmware_asset?(name) }
    end

    def firmware_asset?(name)
      name.start_with?("thingino-") && name.end_with?(".bin") && !name.end_with?("-update.bin")
    end

    def sync_branch(branch, release)
      assets = Array(release["assets"]).each_with_object({}) do |asset, memo|
        name = asset["name"].to_s
        memo[name] = asset if firmware_asset?(name)
      end

      tag = release["tag_name"].to_s
      channel = FirmwareBuild.branch_config(branch)[:channel]
      released_at = released_at_for(release, tag)

      desired = {}
      Camera.where.not(firmware_link: [ nil, "" ]).find_each do |camera|
        asset = assets[camera.firmware_link]
        desired[camera.id] = asset if asset
      end

      desired.each do |camera_id, asset|
        build = FirmwareBuild.find_or_initialize_by(camera_id: camera_id, branch: branch)
        build.assign_attributes(
          release_tag: tag,
          asset_name: asset["name"],
          download_url: download_url_for(tag, asset),
          channel: channel,
          released_at: released_at
        )
        build.save! if build.changed?
      end

      stale = FirmwareBuild.where(branch: branch)
      stale = stale.where.not(camera_id: desired.keys) if desired.any?
      stale.delete_all

      desired.size
    end

    def download_url_for(tag, asset)
      asset["browser_download_url"].presence || "#{RELEASES_DOWNLOAD_BASE}/#{tag}/#{asset["name"]}"
    end

    def released_at_for(release, tag)
      timestamp = release["published_at"] || release["created_at"]
      return Time.zone.parse(timestamp) if timestamp.present?

      date = tag[/\d{4}-\d{2}-\d{2}\z/]
      Date.parse(date).in_time_zone if date
    rescue ArgumentError
      nil
    end

    class HttpClient
      def get_json(url)
        uri = URI.parse(url)
        request = Net::HTTP::Get.new(uri)
        request["User-Agent"] = USER_AGENT
        request["Accept"] = "application/vnd.github+json"
        token = ENV["GITHUB_TOKEN"].presence
        request["Authorization"] = "Bearer #{token}" if token

        response = Net::HTTP.start(
          uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: 30
        ) { |http| http.request(request) }

        raise HttpError.new(url, response.code) unless response.is_a?(Net::HTTPSuccess)

        JSON.parse(response.body.to_s)
      end
    end
end
