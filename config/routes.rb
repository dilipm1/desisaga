Rails.application.routes.draw do
  constraints(host: /\Awww\.desisaga\.com\z/i) do
    match "(*path)", via: %i[ get head ],
          to: redirect(host: "desisaga.com", protocol: "https", status: 301)
  end

  resource :session, only: %i[ new create destroy ]
  get "login", to: "sessions#new", as: :login
  delete "logout", to: "sessions#destroy", as: :logout
  resources :passwords, param: :token, only: %i[ new create edit update ]

  root "pages#home"

  get "coming-soon", to: "pages#coming_soon", as: :coming_soon
  get "about", to: "pages#about", as: :about

  get "up" => "rails/health#show", as: :rails_health_check

  resources :products, only: %i[ index show ], param: :slug
  resource :cart, only: %i[ show destroy ]
  resources :cart_items, only: %i[ create update destroy ]
  get "checkout", to: "checkouts#show"
  post "checkout", to: "checkouts#create"
  get "checkout/success", to: "checkouts#success", as: :checkout_success

  namespace :admin do
    root to: "products#index", as: :root
    resources :products
  end

  # Blazer analytics — admin only (auth via Authentication + blazer.yml before_action_method)
  mount Blazer::Engine, at: "/admin/blazer"

  # Custom error pages via config.exceptions_app = self.routes
  match "/404", to: "errors#not_found", via: :all
end
