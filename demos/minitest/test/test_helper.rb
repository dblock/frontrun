# frozen_string_literal: true

# Load Frontrun before the code under test, so it sees every line run.
require 'minitest/autorun'
require 'frontrun/minitest'
require_relative '../lib/shop'
