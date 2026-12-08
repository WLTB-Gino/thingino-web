require "digest"
require "fileutils"
require "open3"

class TalksController < ApplicationController
  TTS_USER_AGENT = "Mozilla/5.0 (Windows NT 6.1; WOW64) AppleWebKit/534.24 (KHTML, like Gecko) Chrome/11.0.696.68 Safari/534.24".freeze
  MAX_SAY_LENGTH = 200

  def index
    @talks = Talk.all
  end

  def show
    @talk = Talk.find(params[:id])
  end

  def say
    requested = params[:q].to_s
    return render plain: "bad request", status: :bad_request if requested.blank? || requested.length > MAX_SAY_LENGTH

    text = requested.gsub(/[^0-9a-z:. ]/i, "").strip
    return render plain: "bad request", status: :bad_request if text.blank?

    audio_dir = Rails.root.join("shared", "audio")
    filename = "#{Digest::SHA256.hexdigest(text)}.opus"
    filepath = audio_dir.join(filename)

    unless filepath.to_s.start_with?("#{audio_dir}#{File::SEPARATOR}")
      return render plain: "bad request", status: :bad_request
    end

    generate_audio_file(text, filepath) unless File.exist?(filepath)

    send_file filepath, filename: "speech.opus", type: "application/octet-stream"
  end

  private

  def generate_audio_file(text, filepath)
    FileUtils.mkdir_p(filepath.dirname)

    statuses = Open3.pipeline(
      [
        "curl",
        "--get",
        "--silent",
        "--url", "https://translate.google.com/translate_tts",
        "--referer", "https://translate.google.com/",
        "--user-agent", TTS_USER_AGENT,
        "--data-urlencode", "ie=UTF-8",
        "--data-urlencode", "tl=en-US",
        "--data-urlencode", "client=tw-ob",
        "--data-urlencode", "q=#{text}"
      ],
      [
        "ffmpeg",
        "-hide_banner",
        "-loglevel", "error",
        "-i", "-",
        "-c:a", "libopus",
        "-b:a", "32k",
        "-application", "audio",
        "-ar", "16000",
        "-ac", "1",
        filepath.to_s
      ]
    )

    return if statuses.all?(&:success?)

    raise "Failed to generate audio for '#{text}'"
  end
end
