# frozen_string_literal: true

RSpec.describe Calculator do
  describe '#add' do
    it 'adds' do
      expect(described_class.new.add(1, 2)).to eq(ENV['FAIL'] == 'add' ? 4 : 3)
    end

    it 'adds negative numbers' do
      expect(described_class.new.add(-1, -2)).to eq(-3)
    end
  end
end
