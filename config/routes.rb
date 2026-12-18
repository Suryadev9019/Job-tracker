Rails.application.routes.draw do
  get "dashboard", to: "dashboard#index"
  resources :jobs do
    member do
      post :ai_match
    end
    collection do
      get :offers
      post :apply_offer
      post :ai_extract
      get :export
    end
  end
  devise_for :users
  post "demo_login", to: "demo_sessions#create", as: :demo_login
  resource :profile, only: [ :edit, :update ]
  root "jobs#index"
  resources :resumes, only: [ :index, :new, :create, :show, :destroy ] do
    member do
      post :ai_review
    end
  end
  get "up" => "rails/health#show", as: :rails_health_check
end
