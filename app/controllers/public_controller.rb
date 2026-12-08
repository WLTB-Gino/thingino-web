class PublicController < ApplicationController

  def health
    render plain: "OK"
  end
end
