# frozen_string_literal: true

require 'minitest'
require_relative '../frontrun'
require_relative 'minitest/identity'
require_relative 'minitest/adapter'
require_relative 'minitest/plugin'

Frontrun::Minitest::Adapter.install
