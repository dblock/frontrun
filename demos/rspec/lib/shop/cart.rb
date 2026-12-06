# frozen_string_literal: true

module Shop
  # Items to buy, with a discount on large orders.
  class Cart
    attr_reader :items

    def initialize(discount: Discount.new)
      @items = []
      @discount = discount
    end

    def add(item, quantity = 1)
      quantity.times { @items << item }
      self
    end

    def subtotal
      @items.sum(&:price)
    end

    def total
      subtotal - @discount.amount(subtotal)
    end
  end
end
