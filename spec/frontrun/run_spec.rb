# frozen_string_literal: true

RSpec.describe Frontrun::Run do
  it 'records no coverage when coverage does not count lines' do
    config = Frontrun::Configuration.new(root: Dir.pwd)
    allow(Frontrun::Recorder).to receive(:lines?).and_return(false)
    run = described_class.new(config: config, framework: 'rspec')
    expect { run.start(full: true) }.to output(/coverage does not count lines/).to_stderr
    expect(run).not_to be_recording
  end
end
