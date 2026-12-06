# frozen_string_literal: true

require 'bundler/setup'
require_relative 'coverage_setup'

SimpleCov.start do
  skip '/spec/'
  enable_coverage :branch
end

require 'frontrun'

RSpec.configure do |config|
  config.example_status_persistence_file_path = '.rspec_status'
  config.filter_run_when_matching :focus
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
end

Dir[File.join(__dir__, 'support/{fixture_project,git_repo}.rb')].each { |file| require file }
