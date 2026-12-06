# frozen_string_literal: true

RSpec.describe Frontrun do
  it 'has a version' do
    expect(Frontrun::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end
end
