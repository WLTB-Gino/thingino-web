require "test_helper"

class CamerasControllerTest < ActionDispatch::IntegrationTest
  setup do
    @camera = cameras(:one)
  end

  test "should get index" do
    get cameras_url
    assert_response :success
  end

  test "should show camera" do
    get camera_url(@camera)
    assert_response :success
  end
end
