Rails.application.routes.draw do
  root to: "cameras#index"

  devise_for :admin
  namespace :admin do
    resource :dashboard, only: [ :show ], controller: "dashboard"
    resources :pages, controller: "pages", param: :slug
    resources :cameras, controller: "cameras" do
      resources :module_diagrams, controller: "module_diagrams"
      collection do
        post :import_from_github
        post :sync_firmware_builds
      end

      member do
        patch :confirm
      end
    end
  end
  as :admin do
    get "/admin", to: "admin/dashboard#show", as: "admin_root"
    get "/admin/sign_out", to: "devise/sessions#destroy"
  end

  resources :cameras
  post "/cameras/filter", to: "cameras#index", as: :filter_cameras
  resources :pages, only: [ :show ], param: :slug

  get "/about", to: "pages#about", as: "about"
  get "/cloner", to: "pages#cloner", as: "cloner"
  get "/installation", to: "pages#installation", as: "installation"
  get "/mtdcalc", to: "pages#mtdcalc", as: "mtdcalc"
  get "/ramcalc", to: "pages#ramcalc", as: "ramcalc"
  get "/say2", to: "talks#say"
  get "/timer", to: "pages#timer", as: "timer"

  get "up" => "rails/health#show", as: :rails_health_check
  get "health" => "public#health"
end
