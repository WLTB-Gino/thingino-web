module ApplicationHelper
  def all_soc
    # fetch unique non-empty soc fields
    Camera.publicly_visible.select(:soc).distinct.where.not(soc: [ nil, "" ]).order(:soc).pluck(:soc)
  end

  def all_image_sensors
    # fetch unique non-empty image sensors
    Camera.publicly_visible.select(:image_sensor).distinct.where.not(image_sensor: [ nil, "" ]).order(:image_sensor).pluck(:image_sensor)
  end

  def all_wireless_modules
    Camera.distinct_wireless_module_tokens
  end

  def markdown(text)
    options = {
      filter_html:     true,
      hard_wrap:       true,
      link_attributes: { rel: "nofollow", target: "_blank" },
      space_after_headers: true,
      fenced_code_blocks: true
    }

    extensions = {
      autolink:           true,
      superscript:        true,
      disable_indented_code_blocks: true
    }

    renderer = Redcarpet::Render::HTML.new(options)
    markdown = Redcarpet::Markdown.new(renderer, extensions)

    markdown.render(text).html_safe
  end

  def or_na(text)
    if text.blank?
      "n/a"
    else
      text
    end
  end

  def camera_image_src(camera, width: nil, height: nil)
    return asset_path("!photo.webp") unless camera.image.attached?

    return url_for(camera.image) unless camera.image.variable? && (width || height)

    resize_width = width || height
    resize_height = height || width

    variant = camera.image.variant(
      resize_to_limit: [ resize_width, resize_height ],
      format: :webp,
      saver: { quality: 60, strip: true }
    )

    url_for(variant)
  rescue StandardError
    url_for(camera.image)
  end
end
