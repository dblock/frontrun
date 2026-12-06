# frozen_string_literal: true

RSpec.describe Frontrun::Ranker do
  subject(:ranker) { described_class.new(history: history, changes: changes, failed_runs: failed_runs, seed: 7) }

  let(:failed_runs) { 1 }
  let(:changes) { instance_double(Frontrun::Changes, affected: Set['affected', 'both'], test_files: Set['spec/new_spec.rb']) }
  let(:history) do
    {
      'both' => { 'passed' => [false], 'duration' => 1.0 },
      'failed' => { 'passed' => [false, true], 'duration' => 2.0 },
      'fast' => { 'passed' => [true], 'duration' => 0.1 },
      'slow' => { 'passed' => [true], 'duration' => 3.0 }
    }
  end

  it 'puts tests in tiers' do
    expect(ranker.tier('both', 'spec/a_spec.rb')).to eq(1)
    expect(ranker.tier('anything', 'spec/new_spec.rb')).to eq(2)
    expect(ranker.tier('affected', 'spec/a_spec.rb')).to eq(3)
    expect(ranker.tier('failed', 'spec/a_spec.rb')).to eq(5)
    expect(ranker.tier('slow', nil)).to eq(5)
    expect(ranker.tier(nil, nil)).to eq(5)
    expect(ranker.reason(3)).to eq('covers a changed line')
  end

  context 'when failures count over more runs' do
    let(:failed_runs) { 2 }

    it 'remembers older failures' do
      expect(ranker.tier('failed', 'spec/a_spec.rb')).to eq(4)
      expect(ranker).to be_failed('failed')
    end
  end

  it 'runs shorter tests first within a tier' do
    keys = %w[slow fast unknown].sort_by { |key| ranker.sort_key(key, 'spec/a_spec.rb') }
    expect(keys).to eq(%w[unknown fast slow])
  end

  it 'breaks ties with the seed' do
    other = described_class.new(history: {}, changes: changes, failed_runs: 1, seed: 8)
    ids = (1..20).map { |n| "t#{n}" }
    expect(ids.sort_by { |id| ranker.tiebreak(id) }).not_to eq(ids.sort_by { |id| other.tiebreak(id) })
    expect(ranker.tiebreak('t1')).to eq(described_class.new(history: {}, changes: changes, failed_runs: 1, seed: 7).tiebreak('t1'))
    expect(ranker.seed).to eq(7)
  end

  it 'ranks a group by its best test' do
    expect(ranker.group_key('g', [%w[slow spec/a_spec.rb], %w[both spec/a_spec.rb]]).take(2)).to eq([1, 4.0])
    expect(ranker.group_key('g', [], 'spec/new_spec.rb').first).to eq(2)
    expect(ranker.group_key('g', []).first).to eq(5)
  end
end
