require "rails_helper"

# Bots request public pages around the clock. If those requests reach the
# database, Neon's free compute never scales to zero (see DEPLOY.md).
RSpec.describe "Signed-out requests", type: :request do
  it "renders public pages without querying the database" do
    ["/login", privacy_path, terms_path, rails_health_check_path].each do |path|
      expect(queries_during { get path }).to be_empty, "#{path} queried the database"
      expect(response).to have_http_status(:ok)
    end
  end

  it "sends a visitor from Home to sign in without querying the database" do
    expect(queries_during { get root_path }).to be_empty, "#{root_path} queried the database"
    expect(response).to redirect_to("/login")
  end

  def queries_during(&)
    queries = []
    record = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" || payload[:cached] }
    ActiveSupport::Notifications.subscribed(record, "sql.active_record", &)
    queries
  end
end
