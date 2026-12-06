# frozen_string_literal: true

RSpec.describe Shop::Receipt do
  let(:cart) { Shop::Cart.new.add(Shop::Item.new('Book', 25_00), 2).add(Shop::Item.new('Lamp', 60_00)) }

  it 'lists items' do
    expect(described_class.new(cart).lines).to eq(['Book x2 50.00', 'Lamp x1 60.00'])
  end

  it 'totals with discount and tax' do
    expect(described_class.new(cart).to_s).to end_with('Total 106.92')
  end
end
