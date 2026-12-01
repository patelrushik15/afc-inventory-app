require "rails_helper"

RSpec.describe "shared/ui/_reference_field", type: :view do
  it "names its error list as Rails' field_id does" do
    render inline: <<~ERB
      <%= form_with scope: :article, url: "/articles" do |form| %>
        <%= render "shared/ui/reference_field", form: form, attribute: :author_id, label: "Author", value: nil, options: [["Ada", "1"]], errors: ["Author can't be blank"] %>
      <% end %>
    ERB
    document = Nokogiri::HTML.fragment(rendered)

    expect(document.at_css("select#article_author_id")["aria-describedby"]).to eq("article_author_id_errors")
    expect(document.at_css("p#article_author_id_errors").text).to eq("Author can't be blank")
  end

  {
    "unpaired labels" => %w[draft published],
    "grouped options" => [["Group", [["Draft", "draft"]]]],
    "per-option HTML attributes" => [["Draft", "draft", {disabled: true}]]
  }.each do |description, options|
    it "rejects #{description} before rendering mismatched native and enhanced controls" do
      expect do
        render inline: <<~ERB, locals: {options: options}
          <%= form_with scope: :article, url: "/articles" do |form| %>
            <%= render "shared/ui/reference_field", form: form, attribute: :status, label: "Status", value: "draft", options: options %>
          <% end %>
        ERB
      end.to raise_error(ActionView::Template::Error, /reference_field options must be \[label, value\] pairs/)
    end
  end
end
