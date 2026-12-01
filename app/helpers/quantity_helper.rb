module QuantityHelper
  # A stored quantity without trailing zeros ("1", "0.33"); text someone typed is shown as typed.
  def quantity_text(value)
    return value.to_s unless value.is_a?(Numeric)

    ActiveSupport::NumberHelper.number_to_rounded(value, precision: 2, strip_insignificant_zeros: true)
  end
end
