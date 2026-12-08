json.extract! camera, :id, :manufacturer, :model, :variant, :soc, :image_sensor, :wireless_module, :ethernet, :secure_boot, :cloner_mode, :description, :installation, :firmware_link, :created_at, :updated_at
json.url camera_url(camera, format: :json)
