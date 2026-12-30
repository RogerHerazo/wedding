Rails.application.routes.draw do
  namespace :admin do
    resources :rsvps
    resources :users

    root to: "rsvps#index"
  end
  resource :session
  resources :passwords, param: :token
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  scope "(:locale)", locale: /es|en/ do
    root "wedding#show"
    resources :rsvps, only: :create
  end
end
