require "test_helper"

class Admin::PagesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = admins(:one)
    @page = pages(:one)
    sign_in @admin
  end

  test "should show page by slug" do
    get admin_page_url(@page)

    assert_response :success
    assert_match @page.title, response.body
  end

  test "should get edit by slug" do
    get edit_admin_page_url(@page)

    assert_response :success
    assert_match @page.slug, response.body
  end

  test "should update page by slug" do
    patch admin_page_url(@page), params: { page: { title: "Updated title", slug: "installation", content: "Updated body" } }

    assert_redirected_to admin_page_url("installation")
    assert_equal "Updated title", @page.reload.title
  end

  test "should destroy page by slug" do
    assert_difference("Page.count", -1) do
      delete admin_page_url(@page)
    end

    assert_redirected_to admin_pages_url
  end
end
