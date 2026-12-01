require "rails_helper"

RSpec.describe "shared/ui/_field", type: :view do
  before do
    stub_const("Article", Class.new do
      include ActiveModel::Model

      attr_accessor :title, :summary, :author, :author_id

      def self.name = "Article"
    end)
  end

  let(:article) { Article.new }
  let(:document) do
    render inline: <<~ERB, locals: {article: article}
      <%= form_with model: article, url: "/articles" do |form| %>
        <%= render "shared/ui/field", form:, attribute: :title do |aria| %>
          <%= form.label :title %>
          <%= form.text_field :title, aria: %>
        <% end %>
        <%= render "shared/ui/field", form:, attribute: :summary do |aria| %>
          <%= form.label :summary %>
          <%= form.text_area :summary, aria: %>
        <% end %>
        <%= render "shared/ui/field", form:, attribute: :author_id, errors: article.errors.full_messages_for(:author) do |aria| %>
          <%= form.label :author_id %>
          <%= form.select :author_id, [["Ada", "1"]], {include_blank: true}, {aria:} %>
        <% end %>
      <% end %>
    ERB
    Nokogiri::HTML.fragment(rendered)
  end

  it "leaves a valid control without error attributes or an error list" do
    title = document.at_css("#article_title")

    expect(title["aria-invalid"]).to be_nil
    expect(title["aria-describedby"]).to be_nil
    expect(document.css("fieldset.field ul")).to be_empty
  end

  it "points each invalid control at its own error list" do
    article.errors.add(:title, :blank)
    article.errors.add(:summary, :too_long, count: 10)
    article.errors.add(:author, :blank)

    {"article_title" => "Title can't be blank", "article_summary" => "Summary is too long (maximum is 10 characters)",
     "article_author_id" => "Author can't be blank"}.each do |control_id, message|
      control = document.at_css("##{control_id}")
      list = document.at_css("##{control_id}_errors")

      expect(control["aria-invalid"]).to eq("true")
      expect(control["aria-describedby"]).to eq("#{control_id}_errors")
      expect(list.css("li").map(&:text)).to eq([message])
      expect(control.ancestors("fieldset").first).to eq(list.ancestors("fieldset").first)
    end
  end
end
