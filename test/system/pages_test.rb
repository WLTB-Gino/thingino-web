require "application_system_test_case"

class PagesTest < ApplicationSystemTestCase
  setup do
    @page = pages(:one)
  end

  test "visiting the about page" do
    visit about_url

    assert_selector "h1", text: "About the Project"
    assert_text "Thingino is a community-driven, open-source firmware project"
  end

  test "visiting the installation page" do
    visit installation_url

    assert_selector "h1", text: "Thingino Firmware Installation Methods"
    assert_text "Off-board"
  end

  test "visiting the cloner guide" do
    visit cloner_url

    assert_selector "h1", text: "Ingenic USB Cloner Tool and Guide"
    assert_text "Quick Guide (PDF)"
    assert_text "browser-based flashing utility"
  end

  test "visiting the latency timer" do
    visit timer_url

    assert_selector "h1", text: "IPC Latency Test High Precision Timer"
    assert_selector "#time", text: /\d+/
  end

  test "visiting the flash partition calculator" do
    visit mtdcalc_url

    assert_selector "h1", text: "IPC Flash Partitions Calculator"
    assert_text "mtdparts=jz_sfc:256k(uboot),64k(env),192k(config),"
  end

  test "visiting the memory calculator" do
    visit ramcalc_url

    assert_selector "h1", text: "IPC Memory Calculator"
    assert_text "fw_setenv osmem"
    assert_text "setenv osmem"
  end

  test "visiting a published page" do
    visit page_url(@page)
    assert_selector "h1", text: @page.title
    assert_text @page.content
  end
end
