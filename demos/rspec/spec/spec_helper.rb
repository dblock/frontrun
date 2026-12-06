# frozen_string_literal: true

# Load Frontrun before the code under test, so it sees every line run.
require 'frontrun/rspec'
require_relative '../lib/shop'

RSpec.configure do |config|
  config.order = :random
end
