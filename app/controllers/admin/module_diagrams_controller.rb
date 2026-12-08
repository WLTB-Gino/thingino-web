class Admin
  class ModuleDiagramsController < AdminController
    before_action :set_camera
    before_action :set_module_diagram, only: [ :show, :edit, :update, :destroy ]

    def index
      @module_diagrams = @camera.module_diagrams.order(created_at: :desc)
    end

    def show
    end

    def new
      @module_diagram = @camera.module_diagrams.new
    end

    def create
      @module_diagram = @camera.module_diagrams.new(module_diagram_params)

      if @module_diagram.save
        redirect_to admin_camera_path(@camera), notice: "Diagram was successfully created."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @module_diagram.update(module_diagram_params)
        redirect_to admin_camera_path(@camera), notice: "Diagram was successfully updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @module_diagram.destroy
      redirect_to admin_camera_path(@camera), notice: "Diagram was successfully deleted."
    end

    private

    def set_camera
      @camera = Camera.find(params[:camera_id])
    end

    def set_module_diagram
      @module_diagram = @camera.module_diagrams.find(params[:id])
    end

    def module_diagram_params
      params.require(:module_diagram).permit(:title, :description, :image, pinpoints: [ :id, :label, :description, :x, :y, :color ])
    end
  end
end
