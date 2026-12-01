require "rails_helper"

RSpec.describe "Account registration", type: :request do
  let(:registration_parameters) do
    {
      "email" => "new-account@example.com",
      "password" => "a sufficiently long password",
      "password-confirm" => "a sufficiently long password",
      "login-confirm" => "new-account@example.com",
      "name" => "name_updated"
    }
  end

  it "requires Terms acceptance without creating an account" do
    expect {
      post "/create-account", params: registration_parameters
    }.not_to change(User, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "persists submitted registration values and signs the new account in" do
    expect {
      post "/create-account", params: registration_parameters.merge("terms-accepted" => "1")
    }.to change(User, :count).by(1)

    expect(response).to have_http_status(:redirect)
    account = User.find_by!(email: registration_parameters.fetch("email"))
    expect(account.name).to eq("name_updated")

    get account_path

    expect(response).to have_http_status(:ok)
  end
end
