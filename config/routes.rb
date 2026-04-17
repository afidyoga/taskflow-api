Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  # Health check
  get "/health", to: "health#show"
  get "/health/detailed", to: "health#detailed"

  # Devise auth (token-based)
  devise_for :users,
             path: "",
             path_names: { sign_in: "api/v1/auth/login", sign_out: "api/v1/auth/logout", registration: "api/v1/auth/register" },
             controllers: {
               sessions: "api/v1/sessions",
               registrations: "api/v1/registrations"
             }

  namespace :api do
    namespace :v1 do
      # Auth
      scope :auth do
        post   "login",           to: "auth#login"
        post   "register",        to: "auth#register"
        delete "logout",          to: "auth#logout"
        get    "me",              to: "auth#me"
        patch  "me",              to: "auth#update_me"
        post   "change_password", to: "auth#change_password"
      end

      # Projects
      resources :projects do
        member do
          patch :archive
          get   :members
          post  "members/:user_id", to: "project_members#create", as: :add_member
          delete "members/:user_id", to: "project_members#destroy", as: :remove_member
        end

        # Nested Tasks
        resources :tasks do
          member do
            patch :move
            patch :assign
          end

          # Nested Comments & Time Entries
          resources :comments, only: [:index, :create, :destroy]
          resources :time_entries, only: [:index, :create, :update, :destroy]
        end
      end

      # Dashboard
      namespace :dashboard do
        get :overview
        get :my_tasks
        get :activity_feed
        get :statistics
      end

      # Notifications
      resources :notifications, only: [:index, :update, :destroy] do
        collection do
          patch :mark_all_read
        end
      end

      # Search
      get :search, to: "search#index"

      # Users (admin)
      namespace :admin do
        resources :users
        resources :projects, only: [:index, :show, :destroy]
      end
    end
  end

  # Catch-all for undefined routes
  match "*path", to: "application#route_not_found", via: :all
end
