class Admin
  class CamerasController < AdminController
    before_action :set_camera, only: %i[ show edit update destroy confirm ]

    # GET /cameras or /cameras.json
    def index
      @cameras = Camera.with_attached_image.order(review_status: :desc).order("manufacturer, model, variant")
    end

    def import_from_github
      result = GithubCameraImporter.new.import_missing!
      notice = "GitHub import complete: added #{result[:added]} pending camera#{'s' unless result[:added] == 1} from #{result[:scanned]} parsed entries."
      redirect_to admin_cameras_path, notice: notice
    rescue StandardError => e
      redirect_to admin_cameras_path, alert: "GitHub import failed: #{e.message}"
    end

    def sync_firmware_builds
      summary = FirmwareBuildsSync.new.call
      synced = summary.values.sum { |info| info[:built].to_i }
      branches = summary.count { |_branch, info| info[:tag].present? }
      errors = summary.select { |_branch, info| info[:error].present? }

      if errors.any?
        detail = errors.map { |branch, info| "#{branch}: #{info[:error]}" }.join("; ")
        redirect_to admin_dashboard_path, alert: "Firmware sync completed with errors: #{detail}"
      else
        redirect_to admin_dashboard_path, notice: "Firmware sync complete: #{synced} download links across #{branches} branch#{'es' unless branches == 1}."
      end
    rescue StandardError => e
      redirect_to admin_dashboard_path, alert: "Firmware sync failed: #{e.message}"
    end

    def confirm
      @camera.confirmed!
      redirect_to admin_camera_path(@camera), notice: "Camera has been confirmed and is now publicly visible."
    end

    # GET /cameras/1 or /cameras/1.json
    def show
    end

    # GET /cameras/new
    def new
      @camera = Camera.new
      if params[:from]
        proto_camera = Camera.find(params[:from])
        @camera.manufacturer = proto_camera.manufacturer
        @camera.model = proto_camera.model
        @camera.variant = proto_camera.variant
        @camera.soc = proto_camera.soc
        @camera.image_sensor = proto_camera.image_sensor
        @camera.wireless_module = proto_camera.wireless_module
        @camera.ethernet = proto_camera.ethernet
        @camera.secure_boot = proto_camera.secure_boot
        @camera.cloner_mode = proto_camera.cloner_mode
        @camera.description = proto_camera.description
        @camera.installation = proto_camera.installation
        @camera.firmware_link = proto_camera.firmware_link
        # @camera.image = proto_camera.image.dup
      end
    end

    # GET /cameras/1/edit
    def edit
    end

    # POST /cameras or /cameras.json
    def create
      @camera = Camera.new(camera_params)

      respond_to do |format|
        if @camera.save
          format.html { redirect_to admin_camera_path(@camera), notice: "Camera was successfully created." }
          format.json { render :show, status: :created, location: admin_camera_path(@camera) }
        else
          format.html { render :new, status: :unprocessable_entity }
          format.json { render json: @camera.errors, status: :unprocessable_entity }
        end
      end
    end

    # PATCH/PUT /cameras/1 or /cameras/1.json
    def update
      respond_to do |format|
        if @camera.update(camera_params)
          format.html { redirect_to admin_camera_path(@camera), notice: "Camera was successfully updated.", status: :see_other }
          format.json { render :show, status: :ok, location: admin_camera_path(@camera) }
        else
          format.html { render :edit, status: :unprocessable_entity }
          format.json { render json: @camera.errors, status: :unprocessable_entity }
        end
      end
    end

    # DELETE /cameras/1 or /cameras/1.json
    def destroy
      @camera.destroy!

      respond_to do |format|
        format.html { redirect_to admin_cameras_path, notice: "Camera was successfully destroyed.", status: :see_other }
        format.json { head :no_content }
      end
    end

    private
      # Use callbacks to share common setup or constraints between actions.
      def set_camera
        @camera = Camera.find(params.expect(:id))
      end

      # Only allow a list of trusted parameters through.
      def camera_params
        params.expect(camera: [
          :manufacturer, :model, :variant, :soc, :image_sensor, :wireless_module, :ethernet,
          :secure_boot, :cloner_mode, :description, :installation, :firmware_link, :image, :review_status
        ])
      end
  end
end
