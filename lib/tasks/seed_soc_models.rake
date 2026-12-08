namespace :db do
  namespace :seed do
    desc "Import soc models from db/seeds/soc_models.csv"
    task soc_models: :environment do
      require "csv"
      path = Rails.root.join("db", "seeds", "soc_models.csv")
      unless File.exist?(path)
        puts "No soc_models.csv found at #{path}"
        next
      end

      CSV.foreach(path, headers: true) do |row|
        attrs = {
          soc_family: row["soc_family"],
          soc_model: row["soc_model"],
          package: row["package"],
          pins: row["pins"],
          cpu_architecture: row["cpu_architecture"],
          cpu_speed_mhz: row["cpu_speed_mhz"].to_s.strip.empty? ? nil : row["cpu_speed_mhz"].to_i,
          ram_type: row["ram_type"],
          ram_size_mb: row["ram_size_mb"].to_s.strip.empty? ? nil : row["ram_size_mb"].to_i,
          h264_encoding: ActiveModel::Type::Boolean.new.cast(row["h264_encoding"]),
          h265_encoding: ActiveModel::Type::Boolean.new.cast(row["h265_encoding"]),
          jpeg_encoding: ActiveModel::Type::Boolean.new.cast(row["jpeg_encoding"])
        }

        if attrs[:soc_family].blank? || attrs[:soc_model].blank?
          puts "Skipping row with missing family/model: #{row.to_h}"
          next
        end

        SocModel.find_or_create_by!(soc_family: attrs[:soc_family], soc_model: attrs[:soc_model]) do |s|
          s.assign_attributes(attrs)
        end
      end

      puts "Imported soc models from #{path}"
    end
  end
end
