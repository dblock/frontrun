# frozen_string_literal: true

module Minitest
  # Minitest calls this when it starts a run.
  def self.plugin_frontrun_init(options)
    Frontrun::Minitest::Adapter.current&.init(options)
  end
end
