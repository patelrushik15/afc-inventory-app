require "rails_helper"

# Render puts Cloudflare in front of every service: a request arrives from a
# private Render hop with "client, cloudflare-edge" in X-Forwarded-For, the edge
# varies, and anything the client sent itself comes first.
RSpec.describe "Client IP behind Render and Cloudflare", type: :request do
  def get_through_render(headers = {})
    get rails_health_check_path,
      headers: {"X-Forwarded-For" => "203.0.113.7, 198.51.100.85, 172.71.195.123"}.merge(headers),
      env: {"REMOTE_ADDR" => "10.226.90.65"}
  end

  it "resolves request.remote_ip to the client, ignoring a forged prefix" do
    get_through_render

    expect(response).to have_http_status(:ok)
    expect(request.remote_ip).to eq("198.51.100.85")
  end

  it "ignores a forged Client-Ip instead of raising" do
    get_through_render("Client-Ip" => "203.0.113.8")

    expect(response).to have_http_status(:ok)
    expect(request.remote_ip).to eq("198.51.100.85")
    expect(request.ip).not_to eq("203.0.113.8")
  end

  it "ignores a forged Forwarded instead of raising" do
    get_through_render("Forwarded" => "for=203.0.113.8")

    expect(response).to have_http_status(:ok)
    expect(request.remote_ip).to eq("198.51.100.85")
    expect(request.ip).not_to eq("203.0.113.8")
  end
end
