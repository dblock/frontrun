# frozen_string_literal: true

RSpec.describe Shop::Cart do
  subject(:cart) { described_class.new }

  let(:book) { Shop::Item.new('Book', 25_00) }

  it 'adds items' do
    expect(cart.add(book, 2).items).to eq([book, book])
  end

  it 'adds up prices' do
    expect(cart.add(book, 3).subtotal).to eq(75_00)
  end

  it 'discounts large orders' do
    expect(cart.add(book, 4).total).to eq(90_00)
  end
end
