require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "should get about" do
    get about_url
    assert_response :success
  end

  test "should get installation" do
    get installation_url
    assert_response :success
  end

  test "should get cloner" do
    get cloner_url
    assert_response :success
  end

  test "should get timer" do
    get timer_url
    assert_response :success
  end

  test "should get mtdcalc" do
    get mtdcalc_url
    assert_response :success
  end

  test "should get ramcalc" do
    get ramcalc_url
    assert_response :success
  end
end
