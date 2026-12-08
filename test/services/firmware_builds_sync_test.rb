require "test_helper"

class FirmwareBuildsSyncTest < ActiveSupport::TestCase
  class FakeHttp
    def initialize(responses)
      @responses = responses
    end

    def get_json(url)
      response = @responses[url]
      raise FirmwareBuildsSync::HttpError.new(url, "404") unless response

      response
    end
  end

  setup do
    @camera = cameras(:one)
    @camera.update_columns(firmware_link: "thingino-testcam_t31x_gc2053_atbm6031.bin")
    @other = cameras(:two)
    @other.update_columns(firmware_link: "thingino-othercam_t31x_gc2053_atbm6031.bin")
  end

  test "creates builds only for cameras present in each branch's release" do
    http = FakeHttp.new(
      FirmwareBuildsSync::TAGS_API => [
        { "name" => "master-2026-12-04" },
        { "name" => "firmware-2026-11-05" }
      ],
      format(FirmwareBuildsSync::RELEASE_API, "master-2026-12-04") => {
        "tag_name" => "master-2026-12-04",
        "published_at" => "2026-12-04T00:00:00Z",
        "assets" => [
          { "name" => "fleet-index.json", "browser_download_url" => "https://example.test/index.json" },
          { "name" => @camera.firmware_link, "browser_download_url" => "https://example.test/master.bin" }
        ]
      },
      format(FirmwareBuildsSync::RELEASE_API, "firmware-2026-11-05") => {
        "tag_name" => "firmware-2026-11-05",
        "published_at" => "2026-11-05T00:00:00Z",
        "assets" => [
          { "name" => "fleet-index.json", "browser_download_url" => "https://example.test/index.json" },
          { "name" => @other.firmware_link, "browser_download_url" => "https://example.test/ciao.bin" }
        ]
      }
    )

    summary = FirmwareBuildsSync.new(http: http).call

    assert_equal "master-2026-12-04", summary["master"][:tag]
    assert_equal 1, summary["master"][:built]
    assert_equal 1, summary["ciao"][:built]
    assert_nil summary["aperto"][:tag]

    master_build = @camera.firmware_builds.find_by(branch: "master")
    assert_equal "https://example.test/master.bin", master_build.download_url
    assert_equal "Development", master_build.channel
    assert_nil @camera.firmware_builds.find_by(branch: "ciao")
    assert @other.firmware_builds.exists?(branch: "ciao")
  end

  test "removes stale builds when a complete release no longer includes the camera" do
    FirmwareBuild.create!(
      camera: @camera,
      branch: "master",
      release_tag: "master-old",
      asset_name: @camera.firmware_link,
      download_url: "https://example.test/old.bin",
      channel: "Development"
    )

    http = FakeHttp.new(
      FirmwareBuildsSync::TAGS_API => [ { "name" => "master-2026-12-04" } ],
      format(FirmwareBuildsSync::RELEASE_API, "master-2026-12-04") => {
        "tag_name" => "master-2026-12-04",
        "published_at" => "2026-12-04T00:00:00Z",
        "assets" => [
          { "name" => "fleet-index.json", "browser_download_url" => "https://example.test/index.json" },
          { "name" => @other.firmware_link, "browser_download_url" => "https://example.test/other.bin" }
        ]
      }
    )

    FirmwareBuildsSync.new(http: http).call

    assert_not FirmwareBuild.exists?(branch: "master", camera: @camera)
    assert @other.firmware_builds.exists?(branch: "master")
  end

  test "keeps existing builds when the GitHub API errors" do
    FirmwareBuild.create!(
      camera: @camera,
      branch: "master",
      release_tag: "master-2026-12-04",
      asset_name: @camera.firmware_link,
      download_url: "https://example.test/master.bin",
      channel: "Development"
    )

    http = Object.new
    def http.get_json(_url)
      raise FirmwareBuildsSync::HttpError.new("https://api.github.test", "500")
    end

    summary = FirmwareBuildsSync.new(http: http).call

    assert_match(/500/, summary["master"][:error])
    assert FirmwareBuild.exists?(branch: "master", camera: @camera)
  end
end
