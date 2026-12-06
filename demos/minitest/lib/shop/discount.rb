# frozen_string_literal: true

module Shop
  # Takes 10% off orders of 100.00 or more.
  class Discount
    THRESHOLD = 100_00

    def amount(subtotal)
      return 0 if subtotal < THRESHOLD

      subtotal / 10
    end
  end
end
