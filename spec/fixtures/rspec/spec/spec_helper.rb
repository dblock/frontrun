# frozen_string_literal: true

require 'frontrun/rspec'
require_relative '../lib/calculator'

RSpec.configure do |config|
  config.order = :random
end
