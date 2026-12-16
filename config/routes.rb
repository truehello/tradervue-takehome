Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]
  resource :demo_session, only: :create
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"
  resource :schedule, only: :show
  resources :customers, except: :destroy, shallow: true do
    resources :jobs, except: %i[ index destroy ] do
      resources :visits, only: %i[ new create edit update ] do
        resource :cancellation, only: :create
      end
    end
  end
  get "my-visits" => "my_visits#index", as: :my_visits
  resource :dashboard, only: :show
end
