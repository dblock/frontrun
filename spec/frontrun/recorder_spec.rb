# frozen_string_literal: true

RSpec.describe Frontrun::Recorder do
  it 'finds the lines that ran between two snapshots' do
    before = { 'a.rb' => [1, nil, 0, 2], 'b.rb' => [1] }
    after = { 'a.rb' => [1, nil, 1, 3], 'b.rb' => [1], 'c.rb' => [0, 1] }
    expect(described_class.lines_between(before, after)).to eq('a.rb' => [3, 4], 'c.rb' => [2])
  end

  it 'reports lines coverage that is running' do
    expect(Coverage).to be_running
    expect(described_class).to be_lines
    described_class.start
  end

  it 'reports when coverage is not running' do
    allow(Coverage).to receive(:running?).and_return(false)
    expect(described_class).not_to be_lines
  end

  it 'reports coverage without lines' do
    allow(Coverage).to receive(:peek_result).and_return('a.rb' => { methods: {} })
    expect(described_class).not_to be_lines
    allow(Coverage).to receive(:peek_result).and_return({})
    expect(described_class).to be_lines
  end

  it 'snapshots files under the root, except excluded paths' do
    root = File.expand_path('../..', __dir__)
    allow(Coverage).to receive(:peek_result).and_return(
      "#{root}/lib/a.rb" => [1], "#{root}/vendor/b.rb" => [1], '/elsewhere/c.rb' => [1],
      "#{root}/lib/d.rb" => { lines: [0, 1] }, "#{root}/lib/e.rb" => { methods: {} }
    )
    recorder = described_class.new(root: root, exclude: ["#{root}/vendor"])
    expect(recorder.snapshot).to eq('lib/a.rb' => [1], 'lib/d.rb' => [0, 1])
  end

  it 'reuses the relative paths across snapshots' do
    root = File.expand_path('../..', __dir__)
    allow(Coverage).to receive(:peek_result).and_return("#{root}/lib/a.rb" => [1], '/elsewhere/c.rb' => [1])
    recorder = described_class.new(root: root)
    first = recorder.snapshot
    allow(Coverage).to receive(:peek_result).and_return("#{root}/lib/a.rb" => [2], '/elsewhere/c.rb' => [2])
    second = recorder.snapshot
    expect(second).to eq('lib/a.rb' => [2])
    expect(second.keys.first).to be_frozen.and(equal(first.keys.first))
  end
end
