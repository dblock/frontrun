# frozen_string_literal: true

RSpec.describe Frontrun do
  after { described_class.reset! }

  it 'has a version' do
    expect(Frontrun::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end

  it 'changes the configuration in code' do
    described_class.configure { |config| config.failed_runs = 3 }
    expect(described_class.config.failed_runs).to eq(3)
    described_class.reset!
    expect(described_class.config.failed_runs).to eq(1)
  end

  it 'warns once per message' do
    expect { 2.times { described_class.warn_once('once.') } }.to output("frontrun: once.\n").to_stderr
  end
end
