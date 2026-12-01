require "rails_helper"

RSpec.describe "Production idle database traffic" do
  it "keeps Action Cable off the database" do
    adapter = Rails.application.config_for(:cable, env: :production).fetch(:adapter)

    expect(adapter).to(eq("async"), <<~MESSAGE)
      Production Action Cable uses the #{adapter} adapter. A database-backed adapter polls while any tab
      is subscribed, which keeps Neon Free's compute from scaling to zero and spends metered bandwidth.
      See DEPLOY.md#health-sleeping-and-background-work.
      Change this guard with any deliberate move to a shared adapter for multiple processes.
    MESSAGE
  end
end
