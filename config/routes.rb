Rails.application.routes.draw do
  # Render and Docker probe /up, which checks boot and never queries the database.
  get "up", to: "rails/health#show", as: :rails_health_check
  # /ready adds a database round trip. Keep it for a manual or infrequent check: a probe
  # every few seconds would keep Neon from sleeping (see DEPLOY.md).
  get "ready", to: "readiness#show", as: :readiness_check

  get "manifest", to: "rails/pwa#manifest", as: :pwa_manifest
  get "privacy", to: "pages#privacy"
  get "terms", to: "pages#terms"

  # Error pages are reached through config.exceptions_app.
  match "/404", to: "errors#not_found", via: :all
  match "/422", to: "errors#unprocessable", via: :all
  match "/500", to: "errors#internal_error", via: :all

  root "homes#index"

  get "/recipes/new/based_on_options", to: "recipes#new_based_on_options", as: :new_recipe_based_on_options, defaults: {format: :json}
  get "/recipes/:id/edit/based_on_options", to: "recipes#edit_based_on_options", as: :edit_recipe_based_on_options, defaults: {format: :json}
  get "/recipe_ingredients/:id/edit/supply_item_options", to: "recipe_ingredients#edit_supply_item_options", as: :edit_recipe_ingredient_supply_item_options, defaults: {format: :json}
  get "/standard_meals/:id/edit/main_recipe_options", to: "standard_meals#edit_main_recipe_options", as: :edit_standard_meal_main_recipe_options, defaults: {format: :json}
  get "/standard_meals/:id/edit/alternative_recipe_options", to: "standard_meals#edit_alternative_recipe_options", as: :edit_standard_meal_alternative_recipe_options, defaults: {format: :json}
  get "/weekly_menus/:id/edit/standard_week_options", to: "weekly_menus#edit_standard_week_options", as: :edit_weekly_menu_standard_week_options, defaults: {format: :json}
  get "/planned_meals/:id/edit/main_recipe_options", to: "planned_meals#edit_main_recipe_options", as: :edit_planned_meal_main_recipe_options, defaults: {format: :json}
  get "/planned_meals/:id/edit/alternative_recipe_options", to: "planned_meals#edit_alternative_recipe_options", as: :edit_planned_meal_alternative_recipe_options, defaults: {format: :json}
  get "/shopping_list_lines/:id/edit/supply_item_options", to: "shopping_list_lines#edit_supply_item_options", as: :edit_shopping_list_line_supply_item_options, defaults: {format: :json}
  get "/homes/:home_id/weekly_menus/new/standard_week_options", to: "homes/weekly_menus#new_standard_week_options", as: :new_home_weekly_menu_standard_week_options, defaults: {format: :json}
  get "/homes/:home_id/stock_levels/new/supply_item_options", to: "homes/stock_levels#new_supply_item_options", as: :new_home_stock_level_supply_item_options, defaults: {format: :json}
  get "/homes/:home_id/inventory_logs/new/supply_item_options", to: "homes/inventory_logs#new_supply_item_options", as: :new_home_inventory_log_supply_item_options, defaults: {format: :json}
  get "/homes/:home_id/recipes/new/based_on_options", to: "homes/recipes#new_based_on_options", as: :new_home_recipe_based_on_options, defaults: {format: :json}
  get "/recipes/:recipe_id/ingredients/new/supply_item_options", to: "recipes/ingredients#new_supply_item_options", as: :new_recipe_ingredient_supply_item_options, defaults: {format: :json}
  get "/standard_weeks/:standard_week_id/standard_meals/new/main_recipe_options", to: "standard_weeks/standard_meals#new_main_recipe_options", as: :new_standard_week_standard_meal_main_recipe_options, defaults: {format: :json}
  get "/standard_weeks/:standard_week_id/standard_meals/new/alternative_recipe_options", to: "standard_weeks/standard_meals#new_alternative_recipe_options", as: :new_standard_week_standard_meal_alternative_recipe_options, defaults: {format: :json}
  get "/weekly_menus/:weekly_menu_id/planned_meals/new/main_recipe_options", to: "weekly_menus/planned_meals#new_main_recipe_options", as: :new_weekly_menu_planned_meal_main_recipe_options, defaults: {format: :json}
  get "/weekly_menus/:weekly_menu_id/planned_meals/new/alternative_recipe_options", to: "weekly_menus/planned_meals#new_alternative_recipe_options", as: :new_weekly_menu_planned_meal_alternative_recipe_options, defaults: {format: :json}
  get "/planned_meals/:planned_meal_id/change_requests/new/proposed_main_recipe_options", to: "planned_meals/change_requests#new_proposed_main_recipe_options", as: :new_planned_meal_change_request_proposed_main_recipe_options, defaults: {format: :json}
  get "/planned_meals/:planned_meal_id/change_requests/new/proposed_alternative_recipe_options", to: "planned_meals/change_requests#new_proposed_alternative_recipe_options", as: :new_planned_meal_change_request_proposed_alternative_recipe_options, defaults: {format: :json}
  get "/shopping_lists/:shopping_list_id/lines/new/supply_item_options", to: "shopping_lists/lines#new_supply_item_options", as: :new_shopping_list_line_supply_item_options, defaults: {format: :json}
  resources :homes, only: %i[index show new create edit update destroy] do
    resources :weekly_menus, only: %i[index new create], module: :homes
    resources :census_entries, only: %i[index new create], module: :homes
    resources :stock_levels, only: %i[index new create], module: :homes
    resources :inventory_logs, only: %i[index new create], module: :homes
    resources :shopping_lists, only: %i[index new create], module: :homes
    resources :recipes, only: %i[index new create], module: :homes
    resources :memberships, only: %i[index new create], module: :homes
    # The Owner's one editable table of this home's stock level rules.
    resource :ordering_rules, only: %i[show update], module: :homes
    # Recipe import for a home version: link → review (nothing saved) → Save.
    resource :recipe_import, only: %i[new create], controller: "recipe_imports" do
      post :review
    end
  end
  # Recipe import for a shared recipe (the Owner's library).
  resource :recipe_import, only: %i[new create] do
    post :review
  end
  get "reports", to: "reports#show", as: :reports
  resources :memberships, only: %i[show edit update destroy]
  resources :supply_items, only: %i[index show new create edit update destroy]
  resources :recipes, only: %i[index show new create edit update destroy] do
    resources :ingredients, only: %i[index new create], module: :recipes
  end
  resources :recipe_ingredients, only: %i[show edit update destroy]
  resources :standard_weeks, only: %i[index show new create edit update destroy] do
    resources :standard_meals, only: %i[index new create], module: :standard_weeks
  end
  resources :standard_meals, only: %i[show edit update destroy]
  resources :weekly_menus, only: %i[index show edit update destroy] do
    get :print, on: :member
    resources :planned_meals, only: %i[index new create], module: :weekly_menus
  end
  resources :planned_meals, only: %i[show edit update destroy] do
    resources :change_requests, only: %i[index new create], module: :planned_meals
    # Meal Served flow: diners → confirm → options (Log Usage or Edit) → Edit usage. Only create saves.
    resource :meal_service, only: %i[new create], module: :planned_meals do
      post :confirm, action: :check
      get :confirm
      get :options
      get :usage
      post :usage, action: :revise_usage
    end
  end
  resources :meal_services, only: %i[show edit update destroy] do
    resources :usage_logs, only: %i[index], module: :meal_services
  end
  resources :menu_change_requests, only: %i[index show] do
    member do
      patch :approve
      patch :reject
    end
  end
  resources :census_entries, only: %i[show edit update destroy]
  resources :stock_levels, only: %i[index show edit update destroy]
  resources :inventory_logs, only: %i[index show edit update destroy]
  resources :shopping_lists, only: %i[index show destroy] do
    member do
      patch :approve
      patch :generate
    end
    resources :lines, only: %i[index new create], module: :shopping_lists
  end
  resources :purchase_orders, only: %i[index show edit update] do
    member do
      patch :place
      patch :receive_part
      patch :cancel
      patch :receive
    end
    resources :receipt_logs, only: %i[index], module: :purchase_orders
    # Order Received: confirm (new) → Log Receipt, or Edit the rows → Log Receipt. Only create saves.
    resource :receipt, only: %i[new create edit], module: :purchase_orders do
      post :edit, action: :revise
    end
    # Split Receipt: a checklist of the still-pending lines.
    resource :split_receipt, only: %i[new create], module: :purchase_orders
    # Cancel order: the reason and the cancellation in one step.
    resource :cancellation, only: %i[new create], module: :purchase_orders
  end
  resources :shopping_list_lines, only: %i[show edit update destroy]
  resource :account, only: %i[show edit update]
end
