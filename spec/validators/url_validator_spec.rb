require "rails_helper"

RSpec.describe UrlValidator, type: :model do
  subject { record_class.new }

  let(:record_class) do
    Class.new do
      include ActiveModel::Validations

      def self.name = "Record"

      attr_accessor :address

      validates :address, url: true
    end
  end

  it "accepts http and https addresses with a host" do
    is_expected.to allow_values("https://example.com", "http://a.b/c?x=1", "http://localhost:3000")
      .for(:address)
  end

  it "rejects other schemes, addresses without a host, and text that is not a URL" do
    is_expected.not_to allow_values(nil, "", "javascript:alert(1)", "example.com", "https://", "ftp://x.y",
      "https://exa mple.com").for(:address).with_message(:url)
  end
end
