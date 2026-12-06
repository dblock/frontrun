# frozen_string_literal: true

require 'test_helper'

class SubtractTest < Minitest::Test
  def test_subtracts
    assert_equal(ENV['FAIL'] == 'subtract' ? 2 : 1, Calculator.new.subtract(3, 2))
  end

  def test_subtracts_below_zero
    assert_equal(-1, Calculator.new.subtract(2, 3))
  end
end
