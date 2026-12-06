# frozen_string_literal: true

# Loads Minitest test files without running them, and writes their tests to FRONTRUN_LIST_OUTPUT.

require 'json'
require 'minitest'
require_relative '../configuration'
require_relative 'identity'

Minitest.singleton_class.define_method(:run) { |*| true }
ARGV.each { |file| require File.expand_path(file) }

entries = Frontrun::Minitest::Identity.new(Frontrun::Configuration.new).entries
File.write(ENV.fetch('FRONTRUN_LIST_OUTPUT'), JSON.generate(entries.map(&:to_h)))
