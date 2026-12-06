# frozen_string_literal: true

require 'rspec/core'
require_relative '../frontrun'
require_relative 'rspec/identity'
require_relative 'rspec/adapter'

Frontrun::RSpec::Adapter.install
