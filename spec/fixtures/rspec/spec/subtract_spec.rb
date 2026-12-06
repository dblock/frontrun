# frozen_string_literal: true

RSpec.describe Calculator do
  describe '#subtract' do
    it 'subtracts' do
      expect(described_class.new.subtract(3, 2)).to eq(ENV['FAIL'] == 'subtract' ? 2 : 1)
    end

    it 'subtracts' do
      expect(described_class.new.subtract(2, 3)).to eq(-1)
    end
  end
end
