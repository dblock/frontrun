# frozen_string_literal: true

# Loaded with RUBYOPT into the fixture runs and CLI runs that specs start, so their coverage of lib/ counts.

require 'simplecov'

SimpleCov.root(File.expand_path('../..', __dir__))
SimpleCov.command_name("subprocess #{Process.pid}")
SimpleCov.print_error_status = false
SimpleCov.formatter = Class.new { def format(_result) = nil }
SimpleCov.start do
  skip '/spec/'
  enable_coverage :branch
end
