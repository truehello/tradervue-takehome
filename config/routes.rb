Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]
  resource :demo_session, only: :create
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"
  resource :schedule, only: :show
  resources :customers, except: :destroy
  resources :bookings, only: %i[ new create ]
  resources :jobs, only: %i[ show edit update ], shallow: true do
    resource :closure, only: %i[ new create ]
    resources :visits, only: %i[ new create edit update ] do
      resource :cancellation, only: :create
    end
  end
  resources :my_visits, path: "my-visits", only: %i[ index show update ] do
    member do
      patch :start
      patch :finish
    end
  end
  resource :dashboard, only: :show
  resources :job_histories, path: "job-history", only: :show
end
