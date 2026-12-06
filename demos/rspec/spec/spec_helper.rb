# frozen_string_literal: true

# Load Frontrun before the code under test, so it sees every line run.
require 'frontrun/rspec'
require_relative '../lib/shop'

RSpec.configure do |config|
  config.order = :random
  # Frontrun loads from this checkout, so hide its frames as RSpec does for installed gems.
  config.backtrace_exclusion_patterns << %r{/lib/frontrun/}
end
