class UrlValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    uri = URI.parse(value)
    record.errors.add(attribute, :url) unless uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    record.errors.add(attribute, :url)
  end
end
