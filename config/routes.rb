Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  scope "(:locale)", locale: /es|en/ do
    root "wedding#show"
    resources :rsvps, only: :create
  end
end
