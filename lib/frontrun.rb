# frozen_string_literal: true

require_relative 'frontrun/version'
require_relative 'frontrun/error'
require_relative 'frontrun/configuration'
require_relative 'frontrun/store'
require_relative 'frontrun/git'
require_relative 'frontrun/coverage_index'
require_relative 'frontrun/changes'
require_relative 'frontrun/ranker'
require_relative 'frontrun/plan'
require_relative 'frontrun/selection'
require_relative 'frontrun/recorder'
require_relative 'frontrun/run'

# Runs the tests most likely to fail first.
module Frontrun
  class << self
    # The configuration of this process, loaded on first use.
    def config
      @config ||= Configuration.load
    end

    # Yields the configuration to change it in code.
    def configure
      yield config
    end

    # Forgets the configuration, so the next use loads it again.
    def reset!
      @config = nil
    end

    # Prints a warning once per message.
    def warn_once(message)
      @warned ||= {}
      return if @warned[message]

      @warned[message] = true
      Kernel.warn("frontrun: #{message}")
    end
  end
end
