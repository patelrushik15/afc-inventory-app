require "rails_helper"

RSpec.describe RecipeImport::Fetcher do
  subject(:fetcher) { described_class.new }

  def reason_for(url)
    fetcher.fetch(url)
    nil
  rescue described_class::Error => error
    error.reason
  end

  it "fetches a public http or https page" do
    stub_recipe_page("https://recipes.example.com/easy-turkey-chili", "<html>chili</html>")

    page = fetcher.fetch("https://recipes.example.com/easy-turkey-chili")

    expect(page).to have_attributes(url: "https://recipes.example.com/easy-turkey-chili", body: "<html>chili</html>")
  end

  it "refuses anything but an http or https URL" do
    expect(reason_for("ftp://recipes.example.com/chili")).to eq(:invalid_url)
    expect(reason_for("file:///etc/passwd")).to eq(:invalid_url)
    expect(reason_for("javascript:alert(1)")).to eq(:invalid_url)
    expect(reason_for("not a url")).to eq(:invalid_url)
    expect(reason_for("https://user:secret@recipes.example.com/")).to eq(:invalid_url)
  end

  it "refuses loopback, private, link-local, and other non-public addresses before connecting" do
    %w[127.0.0.1 10.1.2.3 172.16.0.5 192.168.1.10 169.254.169.254 100.64.0.1 0.0.0.0 ::1 fd00::1 fe80::1 ::ffff:127.0.0.1].each do |address|
      resolve_host("internal.example.com", address)
      expect(reason_for("http://internal.example.com/recipe")).to eq(:blocked_address), address
    end
    expect(reason_for("http://127.0.0.1:3000/up")).to eq(:blocked_address)
    expect(reason_for("http://[::1]/")).to eq(:blocked_address)
    expect(WebMock).not_to have_requested(:get, /internal\.example\.com/)
  end

  it "follows up to 3 redirects, checking each address" do
    stub_recipe_page("https://a.example.com/1", "", status: 301, headers: {"Location" => "https://a.example.com/2"})
    stub_request(:get, "https://a.example.com/2").to_return(status: 302, headers: {"Location" => "/3"})
    stub_request(:get, "https://a.example.com/3").to_return(status: 302, headers: {"Location" => "https://a.example.com/4"})
    stub_request(:get, "https://a.example.com/4").to_return(status: 200, body: "done")

    expect(fetcher.fetch("https://a.example.com/1")).to have_attributes(url: "https://a.example.com/4", body: "done")
  end

  it "refuses a fourth redirect and a redirect to a private address" do
    stub_recipe_page("https://a.example.com/1", "", status: 301, headers: {"Location" => "https://a.example.com/2"})
    (2..4).each { |step| stub_request(:get, "https://a.example.com/#{step}").to_return(status: 302, headers: {"Location" => "https://a.example.com/#{step + 1}"}) }
    expect(reason_for("https://a.example.com/1")).to eq(:too_many_redirects)

    stub_request(:get, "https://b.example.com/start").to_return(status: 302, headers: {"Location" => "http://169.254.169.254/latest/meta-data"})
    resolve_host("b.example.com")
    expect(reason_for("https://b.example.com/start")).to eq(:blocked_address)
  end

  it "refuses a page larger than the size limit" do
    stub_recipe_page("https://big.example.com/", "x" * (described_class::MAX_BYTES + 1))

    expect(reason_for("https://big.example.com/")).to eq(:too_large)
  end

  it "reports a timeout, an unreachable host, and an error status" do
    resolve_host("slow.example.com")
    stub_request(:get, "https://slow.example.com/").to_timeout
    expect(reason_for("https://slow.example.com/")).to eq(:unreachable)

    allow(Resolv).to receive(:getaddresses).with("missing.example.com").and_return([])
    expect(reason_for("https://missing.example.com/")).to eq(:unreachable)

    stub_recipe_page("https://gone.example.com/", "Not found", status: 404)
    expect(reason_for("https://gone.example.com/")).to eq(:http_error)
  end
end
