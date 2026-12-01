# active_record_doctor lints THIS app's schema. Framework-owned tables follow
# upstream's own schema decisions and are not ours to fix. Everything an
# app adds on top gets the full linting.
#
# Global ignores are for framework-owned sets like these (the pattern the gem
# README documents). For app-specific exceptions, prefer per-detector ignores
# (detector :missing_foreign_keys, ignore_columns: [...]) - see lobsters'
# .active_record_doctor.rb for the exemplar.
framework_tables = %w[
  schema_migrations ar_internal_metadata
]
framework_models = %w[
]

ActiveRecordDoctor.configure do
  global :ignore_tables, framework_tables
  global :ignore_models, framework_models

  # Rodauth owns these auxiliary tables through Sequel and exposes exact nested
  # Active Record models for runtime inspection. Duplicating timestamps or
  # validators would change its storage semantics.
  detector :table_without_timestamps,
    ignore_tables: %w[
      user_password_hashes
      user_password_reset_keys
      user_login_failures
      user_lockouts
      user_remember_keys
    ]

  # Required numbers use numericality; AASM initializes and validates its states.
  # The missing-presence detector recognizes neither mechanism.
  detector :missing_presence_validation,
    ignore_models: %w[
      User::Lockout
      User::LoginFailure
      User::PasswordHash
      User::PasswordResetKey
      User::RememberKey
    ],
    ignore_attributes: %w[
      CensusEntry.resident_count
      InventoryLog.quantity
      MealService.diners_alternative
      MealService.diners_main
      MenuChangeRequest.status
      PurchaseOrder.status
      Recipe.servings
      RecipeIngredient.quantity
      ShoppingList.status
      ShoppingListLine.on_hand_at_generation
      ShoppingListLine.order_quantity
      ShoppingListLine.packs_to_order
      ShoppingListLine.quantity_needed
      ShoppingListLine.received_quantity
      StandardWeek.week_number
      StockLevel.buffer_quantity
      StockLevel.on_hand
      StockLevel.pack_size
      User.account_status
      User.email
    ]

  detector :incorrect_length_validation,
    ignore_attributes: %w[
      User.email
    ]
end
