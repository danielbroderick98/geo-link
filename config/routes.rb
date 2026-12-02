Rails.application.routes.draw do
  # Only approved administrator accounts can sign in.
  get "admin/login", to: "admin/sessions#new", as: :admin_login
  post "admin/login", to: "admin/sessions#create"
  delete "admin/logout", to: "admin/sessions#destroy", as: :admin_logout

  namespace :admin do
    resources :administrators, only: [ :index ]
    resources :access_requests, only: [ :index ] do
      member do
        patch :approve
        patch :reject
      end
    end
    # Display countries and accept submissions for new countries
    resources :countries, only: [ :index, :create, :edit, :update, :destroy ]
    # Routes for listing, creating, editing, and deleting geopolitical events
    resources :geopolitical_events, only: [ :index, :create, :edit, :update, :destroy ]
    # Routes for listing, adding, editing, and deleting relationships
    resources :diplomatic_relationships, only: [ :index, :create, :edit, :update, :destroy ]
    # Routes to list treaties, show the new treaty form, and create a new treaty
    resources :treaties, only: [ :index, :new, :create, :edit, :update, :destroy ]
    # Display participants and save new participant records
    resources :treaty_participants, only: [ :index, :create ]
  end

  namespace :user do
    resources :admin_requests, only: [ :new, :create ]
    # Provides only a country list and individual country pages
    # No routes for creating, editing, or deleting countries
    resources :countries, only: [ :index, :show ]
    # Display the event directory and individual event details
    resources :geopolitical_events, only: [ :index, :show ]
    # Read-only diplomatic relationship list and details pages
    resources :diplomatic_relationships, only: [ :index, :show ]
    # Read-only treaty directory and individual treaty pages
    resources :treaties, only: [ :index, :show ]
  end

  root "home#index"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
