# frozen_string_literal: true

require 'test_helper'

class CartTest < Minitest::Test
  def setup
    @cart = Shop::Cart.new
    @book = Shop::Item.new('Book', 25_00)
  end

  def test_adds_items
    assert_equal([@book, @book], @cart.add(@book, 2).items)
  end

  def test_adds_up_prices
    assert_equal(75_00, @cart.add(@book, 3).subtotal)
  end

  def test_discounts_large_orders
    assert_equal(90_00, @cart.add(@book, 4).total)
  end
end
