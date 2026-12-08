class Admin
  class PagesController < AdminController
    before_action :set_page, only: %i[show edit update destroy]

    def index
      @pages = Page.order(:slug)
    end

    def show
    end

    def new
      @page = Page.new
    end

    def edit
    end

    def create
      @page = Page.new(page_params)

      if @page.save
        redirect_to admin_page_path(@page), notice: "Page was successfully created."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      if @page.update(page_params)
        redirect_to admin_page_path(@page), notice: "Page was successfully updated.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @page.destroy!
      redirect_to admin_pages_path, notice: "Page was successfully deleted.", status: :see_other
    end

    private
      def set_page
        @page = Page.find_by!(slug: params.expect(:slug))
      end

      def page_params
        params.expect(page: [ :title, :slug, :content ])
      end
  end
end
