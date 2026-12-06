# frozen_string_literal: true

RSpec.describe Shop::Discount do
  subject(:discount) { described_class.new }

  it 'takes nothing off small orders' do
    expect(discount.amount(99_99)).to eq(0)
  end

  it 'takes 10% off orders of 100.00' do
    expect(discount.amount(100_00)).to eq(10_00)
  end

  it 'takes 10% off larger orders' do
    expect(discount.amount(250_00)).to eq(25_00)
  end
end
