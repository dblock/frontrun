# frozen_string_literal: true

require 'test_helper'

class AddTest < Minitest::Test
  def test_adds
    assert_equal(ENV['FAIL'] == 'add' ? 4 : 3, Calculator.new.add(1, 2))
  end

  def test_adds_negative_numbers
    assert_equal(-3, Calculator.new.add(-1, -2))
  end
end
