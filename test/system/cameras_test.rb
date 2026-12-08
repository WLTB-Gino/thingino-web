require "application_system_test_case"

class CamerasTest < ApplicationSystemTestCase
  setup do
    @camera = cameras(:one)
  end

  test "visiting the index" do
    visit cameras_url
    assert_selector "h2", text: "Supported Cameras"
    assert_link @camera.full_name
    assert_text @camera.hardware
  end

  test "visiting a camera detail page" do
    visit camera_url(@camera)
    assert_selector "h1", text: @camera.full_name
    assert_text @camera.hardware
    assert_link "Back to cameras", href: cameras_path
    assert_link @camera.firmware_link, href: @camera.firmware_url
  end
end
