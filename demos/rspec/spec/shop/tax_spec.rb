# frozen_string_literal: true

RSpec.describe Shop::Tax do
  it 'charges the rate' do
    expect(described_class.new(0.08).amount(50_00)).to eq(4_00)
  end

  it 'rounds to the cent' do
    expect(described_class.new(0.08).amount(9_99)).to eq(80)
  end
end
