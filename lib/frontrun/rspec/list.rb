# frozen_string_literal: true

# Loads an RSpec suite without running it, and writes its examples to FRONTRUN_LIST_OUTPUT.

require 'json'
require 'rspec/core'
require_relative 'identity'

configuration = RSpec.configuration
RSpec::Core::Runner.new(RSpec::Core::ConfigurationOptions.new(ARGV)).configure($stderr, $stderr)
exit 1 if RSpec.world.wants_to_quit
# RSpec adds its default path only when the command is `rspec`.
configuration.files_or_directories_to_run = [configuration.default_path] if configuration.files_to_run.empty?
configuration.load_spec_files
exit 1 if RSpec.world.wants_to_quit || RSpec.world.rspec_is_quitting

entries = Frontrun::RSpec::Identity.new(RSpec.world.example_groups).entries
File.write(ENV.fetch('FRONTRUN_LIST_OUTPUT'), JSON.generate(entries.map(&:to_h)))
