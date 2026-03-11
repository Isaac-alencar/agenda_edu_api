Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
  #
  namespace :api do
    namespace :v1 do
      resources :schools do
        resources :announcements, module: "schools" do
          post :approve, to: "announcements/approvals#create"
          get :statistics, to: "announcements/statistics#show"
        end
      end

      resources :parents, module: "parents" do
        resources :announcement_deliveries do
          post :mark_as_read, to: "announcement_deliveries/reads#create"
        end
      end
    end
  end
end
