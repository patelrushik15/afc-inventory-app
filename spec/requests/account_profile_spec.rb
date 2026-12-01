require "rails_helper"

RSpec.describe "Account profile", type: :request do
  it "requires authentication to read the account" do
    get account_path

    expect(response).to have_http_status(:redirect)
  end
end
