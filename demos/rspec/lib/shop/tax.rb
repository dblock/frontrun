# frozen_string_literal: true

module Shop
  # Sales tax at a fixed rate, rounded to the cent.
  class Tax
    def initialize(rate)
      @rate = rate
    end

    def amount(total)
      (total * @rate).round
    end
  end
end
