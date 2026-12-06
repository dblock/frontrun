# frozen_string_literal: true

module Shop
  # A printed receipt for a cart, with tax.
  class Receipt
    def initialize(cart, tax: Tax.new(0.08))
      @cart = cart
      @tax = tax
    end

    def lines
      @cart.items.tally.map { |item, count| "#{item.name} x#{count} #{money(item.price * count)}" }
    end

    def total
      @cart.total + @tax.amount(@cart.total)
    end

    def to_s
      [*lines, "Total #{money(total)}"].join("\n")
    end

    private

    def money(cents)
      format('%.2f', cents / 100.0)
    end
  end
end
