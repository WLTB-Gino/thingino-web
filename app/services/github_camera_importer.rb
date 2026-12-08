require "json"
require "net/http"
require "set"

class GithubCameraImporter
  DEFAULT_RELEASES_API_URL = "https://api.github.com/repos/themactep/thingino-firmware/releases?per_page=20".freeze
  MANUFACTURER_NAME_MAP = {
    "ajcloud" => "AJCloud",
    "aosu" => "AOSU",
    "atom" => "ATOM",
    "elife" => "eLife",
    "gncc" => "GNCC",
    "hc" => "HC",
    "iflytek" => "科大讯飞",
    "lsc" => "LSC",
    "okam" => "O-KAM",
    "primecables" => "PrimeCables",
    "sim" => "云台机",
    "tplink" => "TP-Link",
    "wanjiaan" => "万佳安",
    "wuuk" => "WUUK",
    "xvim" => "XVIM",
    "zte" => "ZTE"
  }.freeze

  def initialize(releases_api_url: nil, source_urls: nil)
    configured = releases_api_url || source_urls || ENV.fetch("THINGINO_CAMERAS_SOURCE_URL", nil)
    @releases_api_url = configured.presence || DEFAULT_RELEASES_API_URL
  end

  def import_missing!
    rows, source = fetch_rows_from_sources
    existing_keys = Camera.pluck(:manufacturer, :model, :variant, :soc, :image_sensor, :wireless_module)
      .map { |manufacturer, model, variant, soc, image_sensor, wireless_module| camera_key(manufacturer, model, variant, soc, image_sensor, wireless_module) }
      .to_set
    existing_firmware_artifacts = Camera.where.not(firmware_link: [ nil, "" ]).pluck(:firmware_link)
      .map { |firmware_link| firmware_artifact_key(firmware_link) }
      .reject(&:blank?)
      .to_set

    added = 0

    rows.each do |attrs|
      key = camera_key(attrs[:manufacturer], attrs[:model], attrs[:variant], attrs[:soc], attrs[:image_sensor], attrs[:wireless_module])
      firmware_key = firmware_artifact_key(attrs[:firmware_link])
      next if key.blank? || existing_keys.include?(key)
      next if firmware_key.present? && existing_firmware_artifacts.include?(firmware_key)

      camera = Camera.new(attrs)
      camera.review_status = :pending_review

      if camera.save
        existing_keys << key
        existing_firmware_artifacts << firmware_key if firmware_key.present?
        added += 1
      end
    end

    {
      added: added,
      scanned: rows.size,
      source: source
    }
  end

  private
    def fetch_rows_from_sources
      releases = fetch_json(@releases_api_url)
      rows = rows_from_stable_release_assets(releases)
      return [ rows, @releases_api_url ] if rows.any?

      raise "Unable to fetch stable release images from GitHub releases"
    end

    def fetch_json(source_url)
      uri = URI.parse(source_url)
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: 20) do |http|
        http.get(uri.request_uri, { "User-Agent" => "Thingino-WWW-Importer" })
      end

      raise "Request failed with status #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      body = response.body.to_s.dup.force_encoding("UTF-8").encode("UTF-8", invalid: :replace, undef: :replace, replace: "")

      JSON.parse(body)
    end

    def rows_from_stable_release_assets(raw_releases)
      releases = Array(raw_releases)

      releases.filter_map do |release|
        next unless release.is_a?(Hash)
        next if release["draft"]

        Array(release["assets"]).filter_map do |asset|
          asset_name = asset["name"].to_s
          parse_asset_to_attributes(asset_name)
        end
      end.flatten
    end

    def parse_asset_to_attributes(asset_name)
      return nil unless asset_name.start_with?("thingino-")
      return nil unless asset_name.end_with?(".bin")
      return nil if asset_name.end_with?("-update.bin")
      return nil if asset_name.end_with?(".sha256sum")

      camera_slug = asset_name.delete_prefix("thingino-").delete_suffix(".bin")
      parts = camera_slug.split("_")
      soc_index = parts.find_index { |part| part.match?(/^t\d+[a-z0-9]*$/i) }
      return nil unless soc_index && soc_index > 0

      manufacturer = parts.first
      model_tokens = parts[1...soc_index]
      soc = parts[soc_index]
      image_sensor = parts[soc_index + 1]
      wireless_module = parts[soc_index + 2]

      normalize_attributes(
        "manufacturer" => manufacturer,
        "model" => model_tokens.join(" "),
        "soc" => soc,
        "image_sensor" => image_sensor,
        "wireless_module" => wireless_module,
        "firmware_link" => asset_name
      )
    end

    def normalize_attributes(raw_entry)
      entry = raw_entry.transform_keys(&:to_s)
      parsed_network = parse_network_fields(
        pick(entry, "wireless_module", "wifi", "wireless"),
        pick(entry, "ethernet")
      )

      attrs = {
        manufacturer: normalize_manufacturer(pick(entry, "manufacturer", "brand", "vendor")),
        model: normalize_text(pick(entry, "model", "name")),
        variant: normalize_text(pick(entry, "variant", "revision", "version")),
        soc: normalize_upper_text(pick(entry, "soc")),
        image_sensor: normalize_upper_text(pick(entry, "image_sensor", "sensor")),
        wireless_module: parsed_network[:wireless_module],
        ethernet: parsed_network[:ethernet],
        secure_boot: parse_boolean(pick(entry, "secure_boot")),
        cloner_mode: parse_boolean(pick(entry, "cloner_mode")),
        description: normalize_text(pick(entry, "description")),
        installation: normalize_text(pick(entry, "installation")),
        firmware_link: normalize_text(pick(entry, "firmware_link", "firmware"))
      }

      attrs[:manufacturer] = attrs[:manufacturer].to_s.strip
      attrs[:model] = attrs[:model].to_s.strip
      attrs[:variant] = attrs[:variant].to_s.strip.presence

      return nil if attrs[:manufacturer].blank? || attrs[:model].blank?

      attrs
    end

    def pick(entry, *keys)
      keys.each do |key|
        value = entry[key]
        return value if value.present?
      end

      nil
    end

    def parse_boolean(value)
      case value.to_s.strip.downcase
      when "1", "true", "yes", "y", "on"
        true
      when "0", "false", "no", "n", "off"
        false
      else
        nil
      end
    end

    def normalize_text(value)
      return nil if value.nil?

      value.to_s
        .dup
        .force_encoding("UTF-8")
        .encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
        .strip
        .presence
    end

    def normalize_upper_text(value)
      normalized = normalize_text(value)
      return nil if normalized.blank?

      normalized.upcase
    end

    def parse_network_fields(wireless_value, ethernet_value)
      normalized_wireless = normalize_upper_text(wireless_value)
      ethernet_from_field = parse_boolean(ethernet_value)

      return { wireless_module: nil, ethernet: ethernet_from_field } if normalized_wireless.blank?

      parts = normalized_wireless.split("+").map(&:strip).reject(&:blank?)
      eth_present = parts.any? { |part| part == "ETH" }
      cleaned_parts = parts.reject { |part| part == "ETH" }
      cleaned_wireless = cleaned_parts.join("+").presence

      {
        wireless_module: cleaned_wireless,
        ethernet: ethernet_from_field.nil? ? eth_present : ethernet_from_field
      }
    end

    def normalize_manufacturer(value)
      normalized = normalize_text(value)
      return nil if normalized.blank?

      dictionary_key = normalized.downcase.gsub(/[^a-z0-9]/, "")
      return MANUFACTURER_NAME_MAP[dictionary_key] if MANUFACTURER_NAME_MAP.key?(dictionary_key)

      normalized.tr("_-", " ").squish.titleize
    end

    def camera_key(manufacturer, model, variant, soc = nil, image_sensor = nil, wireless_module = nil)
      [ manufacturer, model, variant, soc, image_sensor, wireless_module ].map { |value| value.to_s.strip.downcase }.join("|")
    end

    def firmware_artifact_key(firmware_link)
      normalized = normalize_text(firmware_link)
      return nil if normalized.blank?

      File.basename(normalized).downcase
    end
end
