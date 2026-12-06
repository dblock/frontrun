# frozen_string_literal: true

require 'test_helper'

class ReceiptTest < Minitest::Test
  def setup
    @cart = Shop::Cart.new.add(Shop::Item.new('Book', 25_00), 2).add(Shop::Item.new('Lamp', 60_00))
  end

  def test_lists_items
    assert_equal(['Book x2 50.00', 'Lamp x1 60.00'], Shop::Receipt.new(@cart).lines)
  end

  def test_totals_with_discount_and_tax
    assert(Shop::Receipt.new(@cart).to_s.end_with?('Total 106.92'))
  end
end
