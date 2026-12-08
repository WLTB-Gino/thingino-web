class PagesController < ApplicationController
  def show
    @page = Page.find_by!(slug: params.expect(:slug))
  end

  def about
    render "about"
  end

  def installation
    render "installation"
  end

  def cloner
    render "cloner"
  end

  def timer
    render "timer"
  end

  def mtdcalc
    render "mtdcalc"
  end

  def ramcalc
    render "ramcalc"
  end
end
