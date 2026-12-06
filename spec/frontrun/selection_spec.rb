# frozen_string_literal: true

RSpec.describe Frontrun::Selection do
  subject(:selection) { described_class.new(plan, scope) }

  let(:scope) { 'affected' }
  let(:reason) { nil }
  let(:tiers) { { 'both' => 1, 'new' => 2, 'changed' => 3, 'failed' => 4, 'other' => 5 } }
  let(:ranker) { instance_double(Frontrun::Ranker) }
  let(:plan) { instance_double(Frontrun::Plan, ranker: ranker, full_reason: reason) }
  let(:entries) { tiers.keys.map { |key| Struct.new(:key, :file).new(key, 'spec/file_spec.rb') } }

  before { allow(ranker).to receive(:tier) { |key, _file| tiers.fetch(key) } }

  def selected
    entries.map(&:key).select { |key| selection.include?(key, 'spec/file_spec.rb') }
  end

  it 'selects tiers 1 to 3 when affected' do
    expect(selected).to eq(%w[both new changed])
    expect(selection.summary(entries)).to eq('running 3 of 5 tests: 2 cover changed lines, 1 is in a changed test file.')
  end

  context 'when likely' do
    let(:scope) { 'likely' }

    it 'adds tier 4' do
      expect(selected).to eq(%w[both new changed failed])
      expect(selection.summary(entries)).to eq(
        'running 4 of 5 tests: 2 cover changed lines, 1 is in a changed test file, 1 failed recently.'
      )
    end
  end

  context 'with one test in each tier' do
    let(:tiers) { { 'a' => 3, 'b' => 2, 'c' => 2, 'd' => 5 } }

    it 'counts in the singular and plural' do
      expect(selection.summary(entries)).to eq('running 3 of 4 tests: 1 covers a changed line, 2 are in changed test files.')
    end
  end

  context 'when nothing is affected' do
    let(:tiers) { { 'failed' => 4, 'other' => 5 } }

    it 'selects nothing' do
      expect(selected).to be_empty
      expect(selection.summary(entries)).to eq('no tests cover the changes.')
    end
  end

  context 'when a change maps to no test' do
    let(:reason) { 'lib/new.rb is new' }

    it 'selects every test' do
      expect(selected).to eq(tiers.keys)
      expect(selection.summary(entries)).to eq('running every test because lib/new.rb is new.')
    end
  end
end
