require "rails_helper"

RSpec.describe "Legal page links", type: :request do
  {
    "a browser" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36",
    "an iOS shell" => "Foundation/1.0; Hotwire Native iOS; Turbo Native iOS; bridge-components: []",
    "an Android shell" => "Hotwire Native Android; Turbo Native Android"
  }.each do |client, user_agent|
    it "links the privacy policy and terms from the footer in #{client}" do
      get privacy_path, headers: {"User-Agent" => user_agent}

      expect(response).to have_http_status(:ok)
      links = response.parsed_body.css("body > footer a")
      expect(links.pluck("href")).to eq([privacy_path, terms_path])
      expect(links.map(&:text)).to eq([I18n.t("pages.privacy.heading"), I18n.t("pages.terms.heading")])
    end
  end
end
