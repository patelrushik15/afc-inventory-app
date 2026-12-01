module ApplicationHelper
  def full_page_title
    page_title = content_for(:title).presence
    titles = hotwire_native_app? ? [page_title] : [page_title, t("app_name")]

    safe_join(titles.compact.presence || [t("app_name")], " · ")
  end

  # I18n.t, not the t view helper, which would mark a label whose key ends in _html as safe HTML.
  def enum_label(record, attribute)
    I18n.t("enums.#{record.model_name.i18n_key}.#{attribute}.#{record.public_send(attribute)}")
  end
end
