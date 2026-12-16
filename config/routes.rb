Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]
  resource :demo_session, only: :create
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"
  resource :schedule, only: :show
  get "my-visits" => "my_visits#index", as: :my_visits
  resource :dashboard, only: :show
end
