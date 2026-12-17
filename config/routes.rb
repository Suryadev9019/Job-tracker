Rails.application.routes.draw do
  get "dashboard", to: "dashboard#index"
  resources :jobs do
    collection do
      get :offers
      post :apply_offer
    end
  end
  devise_for :users
  post "demo_login", to: "demo_sessions#create", as: :demo_login
  resource :profile, only: [:edit,:update]
  root "jobs#index"
  resources :resumes, only: [:index, :new, :create, :show, :destroy]
  get "up" => "rails/health#show", as: :rails_health_check  
end
