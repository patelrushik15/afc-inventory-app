RSpec.configure do |config|
  config.before do
    FactoryBot.rewind_sequence(:standard_meal, :day)
    FactoryBot.rewind_sequence(:planned_meal, :day)
  end
end
