Rails.application.routes.draw do
  namespace :admin do
    resources :invitations do
      post :sync_wallet, on: :member
    end
    resources :guests
    resources :tables
    resources :users

    root to: "invitations#index"
  end

  resource :session
  resources :passwords, param: :token

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  scope "(:locale)", locale: /es|en/ do
    root "wedding#show"
    get "support", to: "wedding#support", as: :support
    get "i/:token", to: "invitations#show", as: :invitation
    get "i/:token/wallet", to: "invitations#wallet", as: :invitation_wallet
    patch "i/:token/rsvp", to: "invitations#update", as: :invitation_rsvp
  end
end
