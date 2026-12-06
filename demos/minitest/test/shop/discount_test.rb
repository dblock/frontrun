# frozen_string_literal: true

require 'test_helper'

class DiscountTest < Minitest::Test
  def test_takes_nothing_off_small_orders
    assert_equal(0, Shop::Discount.new.amount(99_99))
  end

  def test_takes_ten_percent_off_orders_of_one_hundred
    assert_equal(10_00, Shop::Discount.new.amount(100_00))
  end

  def test_takes_ten_percent_off_larger_orders
    assert_equal(25_00, Shop::Discount.new.amount(250_00))
  end
end
