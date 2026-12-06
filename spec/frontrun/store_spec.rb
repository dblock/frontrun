# frozen_string_literal: true

require 'tmpdir'

RSpec.describe Frontrun::Store do
  subject(:store) { described_class.new(dir) }

  let(:dir) { File.join(Dir.mktmpdir('frontrun-store'), 'data') }
  let(:tests) { { 'a' => { 'file' => 'spec/a_spec.rb', 'lines' => { 'lib/a.rb' => [1, 2] } } } }

  after { FileUtils.rm_rf(File.dirname(dir)) }

  def write(name, content)
    FileUtils.mkdir_p(dir)
    File.write(File.join(dir, name), content)
  end

  it 'has no data at first' do
    expect(store.baseline).to be_nil
    expect(store.baseline_problem).to eq('there is no baseline yet')
    expect(store.coverage).to be_nil
    expect(store.history).to eq({})
  end

  it 'writes and reads a baseline' do
    store.write_baseline(sha: 'abc', framework: 'rspec', tests: tests)
    reread = described_class.new(dir)
    expect(reread.baseline).to include('format' => 1, 'sha' => 'abc', 'framework' => 'rspec', 'tests' => 1, 'ruby' => RUBY_VERSION)
    expect(reread.coverage).to eq(tests)
    expect(reread.baseline_problem).to be_nil
    expect(Dir.children(dir).sort).to eq(%w[baseline.json coverage.json.gz])
  end

  it 'rejects a baseline in another format' do
    write('baseline.json', '{"format":0}')
    expect(store.baseline_problem).to eq('the baseline has another data format')
  end

  it 'rejects a baseline from another Ruby' do
    write('baseline.json', '{"format":1,"ruby":"2.7.8"}')
    expect(store.baseline_problem).to eq('the baseline was recorded with Ruby 2.7.8')
  end

  it 'rejects a baseline without a coverage map' do
    write('baseline.json', JSON.generate('format' => 1, 'ruby' => RUBY_VERSION))
    expect(store.baseline_problem).to eq('the coverage map is missing')
  end

  it 'ignores corrupt files' do
    write('baseline.json', '{')
    write('history.json', '[]')
    write('coverage.json.gz', 'not gzip')
    expect(store.baseline).to be_nil
    expect(store.history).to eq({})
    expect(store.coverage).to be_nil
  end

  it 'keeps the last results of each test' do
    12.times { |run| store.update_history({ 'a' => { file: 'spec/a_spec.rb', passed: run.even?, duration: 0.5 } }) }
    entry = described_class.new(dir).history['a']
    expect(entry['passed'].size).to eq(described_class::HISTORY_SIZE)
    expect(entry).to include('file' => 'spec/a_spec.rb', 'duration' => 0.5)
    expect(entry['passed'].last).to be(false)
  end

  it 'forgets tests that are no longer kept' do
    store.update_history({ 'a' => { file: 'a', passed: true, duration: 1 }, 'b' => { file: 'b', passed: true, duration: 1 } })
    store.update_history({ 'a' => { file: 'a', passed: true, duration: 2 } }, keep: ['a'])
    expect(store.history.keys).to eq(['a'])
  end

  it 'takes the Ruby series from a version' do
    expect(described_class.ruby_series('3.3.10')).to eq('3.3')
    expect(described_class.ruby_series(nil)).to be_nil
  end
end
