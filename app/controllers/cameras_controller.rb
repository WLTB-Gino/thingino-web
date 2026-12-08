class CamerasController < ApplicationController
  before_action :set_camera, only: %i[ show ]

  # GET /cameras or /cameras.json
  def index
    @total_supported_cameras = Camera.publicly_visible.count
    filter = normalized_filter
    @available_filter_options = available_filter_options(filter)
    @applied_filter_parameters = []
    filter[:soc].each { |value| @applied_filter_parameters << [ "SoC", value ] }
    filter[:image_sensor].each { |value| @applied_filter_parameters << [ "Image sensor", value ] }
    filter[:wireless_module].each { |value| @applied_filter_parameters << [ "Wireless module", value ] }
    @applied_filter_parameters << [ "Text", filter[:text] ] if filter[:text].present?
    @filters_applied = @applied_filter_parameters.any?

    @cameras = filtered_cameras(filter)

    if request.xhr?
      render json: {
        results_html: render_to_string(partial: "results", formats: [ :html ], layout: false),
        available_filter_options: @available_filter_options,
        filters_applied: @filters_applied
      }
    end
  end

  # GET /cameras/1 or /cameras/1.json
  def show
    if request.xhr?
      render partial: "modal", locals: { camera: @camera }, layout: false
    end
  end

  private
    def normalized_filter
      {
        soc: normalized_filter_values(:soc),
        image_sensor: normalized_filter_values(:image_sensor),
        wireless_module: normalized_filter_values(:wireless_module),
        text: normalized_filter_text
      }
    end

    def normalized_filter_values(key)
      Array(params.dig(:filter, key))
        .map { |value| value.to_s.strip }
        .reject(&:blank?)
        .uniq
    end

    def normalized_filter_text
      params.dig(:filter, :text).to_s.strip
    end

    def available_filter_options(filter)
      cache_key = [ "available_filter_options", filter.hash, Camera.maximum(:updated_at) ]
      Rails.cache.fetch(cache_key) do
        {
          soc: distinct_non_blank_values(base_filtered_scope(filter, exclude: :soc), :soc),
          image_sensor: distinct_non_blank_values(base_filtered_scope(filter, exclude: :image_sensor), :image_sensor),
          wireless_module: available_wireless_modules(filter)
        }
      end
    end

    def distinct_non_blank_values(scope, column)
      scope.where.not(column => [ nil, "" ]).distinct.order(column).pluck(column)
    end

    def available_wireless_modules(filter)
      base_scope = base_filtered_scope(filter, exclude: :wireless_module)
      all_modules = Camera.distinct_wireless_module_tokens

      all_modules.select do |wireless_module|
        apply_wireless_module_filter(base_scope, [ wireless_module ]).exists?
      end
    end

    def filtered_cameras(filter)
      base_filtered_scope(filter).order("LOWER(manufacturer), model, soc, image_sensor, wireless_module")
    end

    def base_filtered_scope(filter, exclude: nil)
      cameras = Camera.publicly_visible
      cameras = cameras.where(soc: filter[:soc]) if exclude != :soc && filter[:soc].any?
      cameras = cameras.where(image_sensor: filter[:image_sensor]) if exclude != :image_sensor && filter[:image_sensor].any?

      if exclude != :wireless_module && filter[:wireless_module].any?
        cameras = apply_wireless_module_filter(cameras, filter[:wireless_module])
      end

      if exclude != :text && filter[:text].present?
        cameras = cameras.where("manufacturer LIKE :text OR model LIKE :text OR variant LIKE :text", text: "%#{filter[:text]}%")
      end

      cameras
    end

    def apply_wireless_module_filter(scope, wireless_modules)
      clauses = wireless_modules.map { "('+' || wireless_module || '+') LIKE ?" }.join(" OR ")
      matches = wireless_modules.map { |value| "%+#{value}+%" }
      scope.where(clauses, *matches)
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_camera
      @camera = Camera.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def camera_params
      params.require(:camera).permit(:manufacturer, :model, :variant, :soc, :image_sensor, :wireless_module, :ethernet,
        :secure_boot, :cloner_mode, :description, :installation, :firmware_link)
    end
end
