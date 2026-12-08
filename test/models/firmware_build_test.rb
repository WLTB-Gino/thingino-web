require "test_helper"

class FirmwareBuildTest < ActiveSupport::TestCase
  test "branch label, channel and ordering come from the branch config" do
    build = FirmwareBuild.new(branch: "ciao")

    assert_equal "Ciao", build.branch_label
    assert_equal "Stable", build.channel
    assert build.stable?
  end

  test "unknown branches fall back to a humanized label" do
    build = FirmwareBuild.new(branch: "nightly")

    assert_equal "Nightly", build.branch_label
    assert_nil build.channel
    assert_not build.stable?
  end

  test "ordered scope puts the configured branches first" do
    camera = cameras(:one)
    %w[piuma master ciao].each do |branch|
      FirmwareBuild.create!(
        camera: camera,
        branch: branch,
        release_tag: "#{branch}-2026-12-04",
        asset_name: "thingino-#{branch}.bin",
        download_url: "https://example.test/#{branch}.bin"
      )
    end

    assert_equal %w[ciao master piuma], camera.firmware_builds.ordered.map(&:branch)
  end
end
