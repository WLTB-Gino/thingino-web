require "test_helper"

class CamerasFilteringTest < ActionDispatch::IntegrationTest
  setup do
    @camera = cameras(:one)
    @camera.update!(review_status: :confirmed)
    @matching_camera = Camera.create!(
      manufacturer: "FilterCo",
      model: "Alpha",
      variant: "Rev A",
      soc: "T31",
      image_sensor: "IMX335",
      wireless_module: "RTL8189",
      ethernet: true,
      secure_boot: false,
      cloner_mode: false,
      description: "Camera used for index filter testing",
      installation: "Install notes",
      firmware_link: "thingino.bin",
      review_status: :confirmed
    )
    @second_matching_camera = Camera.create!(
      manufacturer: "FilterCo",
      model: "Beta",
      variant: "Rev B",
      soc: "T40",
      image_sensor: "GC2053",
      wireless_module: "ESP8089",
      ethernet: false,
      secure_boot: false,
      cloner_mode: false,
      description: "Second camera used for multi-option filter testing",
      installation: "Install notes",
      firmware_link: "thingino-beta.bin",
      review_status: :confirmed
    )
    @pending_camera = Camera.create!(
      manufacturer: "PendingCo",
      model: "Gamma",
      variant: "Rev C",
      soc: "T31",
      image_sensor: "IMX335",
      wireless_module: "RTL8189",
      ethernet: false,
      secure_boot: false,
      cloner_mode: false,
      description: "Pending camera should not be public yet",
      installation: "Install notes",
      firmware_link: "thingino-pending.bin",
      review_status: :pending_review
    )
  end

  test "index renders all cameras when no filter is applied" do
    get cameras_url

    assert_response :success
    assert_select "#cameras .card", Camera.publicly_visible.count
    assert_select ".applied-filters", 0
    assert_select "a.camera-modal-link", text: /#{Regexp.escape(@pending_camera.full_name)}/, count: 0
  end

  test "index renders checkbox limiter fields" do
    get cameras_url

    assert_response :success
    assert_select '.offcanvas-header.filter-offcanvas-header input.btn.btn-primary[type="submit"][value="Apply Filters"]', 0
    assert_select ".offcanvas-header.filter-offcanvas-header a.btn.btn-outline-warning", text: "Clear", count: 1
    assert_select ".offcanvas-body .d-flex.gap-2.mt-3", 0
    assert_select ".filter-checkbox-list.gap-1.small", minimum: 3
    assert_select ".filter-checkbox-list.filter-checkbox-list--two", minimum: 1
    assert_select ".filter-checkbox-list.filter-checkbox-list--three", minimum: 2
    assert_select ".filter-checkbox-list.filter-checkbox-list--three.filter-checkbox-list-soc", 1
    assert_select 'input[type="checkbox"][name="filter[soc][]"]', minimum: 1
    assert_select 'input[type="checkbox"][name="filter[image_sensor][]"]', minimum: 1
    assert_select 'input[type="checkbox"][name="filter[wireless_module][]"]', minimum: 1
  end

  test "index disables unmatched filter options" do
    get cameras_url, params: { filter: { soc: [ @matching_camera.soc ] } }

    assert_response :success
    assert_select 'input[type="checkbox"][name="filter[image_sensor][]"][value=?][disabled]', @second_matching_camera.image_sensor, minimum: 1
    assert_select 'input[type="checkbox"][name="filter[image_sensor][]"][value=?]:not([disabled])', @matching_camera.image_sensor, minimum: 1
  end

  test "index renders cameras when limiter is applied" do
    get cameras_url, params: { filter: { soc: [ @matching_camera.soc ], text: @matching_camera.manufacturer } }

    assert_response :success
    assert_select ".applied-filters", text: /Applied filters:/
    assert_select ".applied-filter-param", text: /#{Regexp.escape(@matching_camera.soc)}/
    assert_select ".applied-filter-param", text: /#{Regexp.escape(@matching_camera.manufacturer)}/
    assert_select "a.camera-modal-link", text: /#{Regexp.escape(@matching_camera.full_name)}/
  end

  test "index accepts multiple options per checkbox filter" do
    get cameras_url, params: { filter: { soc: [ @matching_camera.soc, @second_matching_camera.soc ] } }

    assert_response :success
    assert_select ".applied-filter-param", text: /#{Regexp.escape(@matching_camera.soc)}/
    assert_select ".applied-filter-param", text: /#{Regexp.escape(@second_matching_camera.soc)}/
    assert_select "a.camera-modal-link", text: /#{Regexp.escape(@matching_camera.full_name)}/
    assert_select "a.camera-modal-link", text: /#{Regexp.escape(@second_matching_camera.full_name)}/
  end

  test "wireless module filter matches exact chip tokens" do
    exact_match = Camera.create!(
      manufacturer: "WirelessCo",
      model: "Exact",
      variant: "Rev A",
      soc: "T31",
      image_sensor: "IMX335",
      wireless_module: "ATBM6012B",
      ethernet: false,
      secure_boot: false,
      cloner_mode: false,
      description: "Exact wireless module match",
      installation: "Install notes",
      firmware_link: "thingino-exact.bin",
      review_status: :confirmed
    )
    combined_match = Camera.create!(
      manufacturer: "WirelessCo",
      model: "Combo",
      variant: "Rev B",
      soc: "T31",
      image_sensor: "IMX335",
      wireless_module: "ATBM6012B+RTL8189",
      ethernet: false,
      secure_boot: false,
      cloner_mode: false,
      description: "Combined wireless module match",
      installation: "Install notes",
      firmware_link: "thingino-combo.bin",
      review_status: :confirmed
    )
    suffix_match = Camera.create!(
      manufacturer: "WirelessCo",
      model: "Suffix",
      variant: "Rev C",
      soc: "T31",
      image_sensor: "IMX335",
      wireless_module: "ATBM6012BX",
      ethernet: false,
      secure_boot: false,
      cloner_mode: false,
      description: "Suffix wireless module should not match",
      installation: "Install notes",
      firmware_link: "thingino-suffix.bin",
      review_status: :confirmed
    )

    get cameras_url, params: { filter: { wireless_module: [ "ATBM6012B" ] } }

    assert_response :success
    assert_select ".applied-filter-param", text: /ATBM6012B/
    assert_select "a.camera-modal-link", text: /#{Regexp.escape(exact_match.full_name)}/
    assert_select "a.camera-modal-link", text: /#{Regexp.escape(combined_match.full_name)}/
    assert_select "a.camera-modal-link", text: /#{Regexp.escape(suffix_match.full_name)}/, count: 0
  end

  test "xhr post index renders results payload for live filtering" do
    post filter_cameras_url, params: { filter: { soc: [ @matching_camera.soc ] } }, headers: { "X-Requested-With": "XMLHttpRequest" }

    assert_response :success
    payload = JSON.parse(@response.body)

    assert_includes payload["results_html"], "Applied filters:"
    assert_includes payload["results_html"], "id=\"cameras\""
    refute_includes payload["results_html"], "<article>"
    assert_includes payload["results_html"], "filterOffcanvas"
    assert_includes payload["available_filter_options"]["image_sensor"], @matching_camera.image_sensor
    refute_includes payload["available_filter_options"]["image_sensor"], @second_matching_camera.image_sensor
    assert_equal true, payload["filters_applied"]
  end

  test "xhr show renders modal partial" do
    get camera_url(@camera), headers: { "X-Requested-With": "XMLHttpRequest" }

    assert_response :success
    assert_includes @response.body, "cameraModal-#{@camera.id}"
    assert_includes @response.body, "modal-dialog"
    refute_includes @response.body, "offcanvas offcanvas-end"
  end
end
