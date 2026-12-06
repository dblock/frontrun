# frozen_string_literal: true

require 'test_helper'

class TaxTest < Minitest::Test
  def test_charges_the_rate
    assert_equal(4_00, Shop::Tax.new(0.08).amount(50_00))
  end

  def test_rounds_to_the_cent
    assert_equal(80, Shop::Tax.new(0.08).amount(9_99))
  end
end
