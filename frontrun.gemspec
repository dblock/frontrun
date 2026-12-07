# frozen_string_literal: true

$LOAD_PATH.push File.expand_path('lib', __dir__)
require 'frontrun/version'

Gem::Specification.new do |s|
  s.name        = 'frontrun'
  s.version     = Frontrun::VERSION
  s.authors     = ['Daniel Doubrovkine']
  s.email       = ['dblock@users.noreply.github.com']
  s.homepage    = 'https://github.com/dblock/frontrun-rb'
  s.summary     = 'Run the tests most likely to fail first.'
  s.description = 'Orders RSpec and Minitest tests so that those covering changed code and those that failed recently run first, and lists them for other test runners.'
  s.license     = 'MIT'
  s.required_ruby_version = '>= 3.3'

  s.files         = %w[CHANGELOG.md LICENSE.txt README.md] + Dir['lib/**/*.rb'] + ['exe/frontrun']
  s.require_paths = ['lib']
  s.bindir        = 'exe'
  s.executables   = ['frontrun']
  s.metadata = {
    'bug_tracker_uri' => 'https://github.com/dblock/frontrun-rb/issues',
    'changelog_uri' => 'https://github.com/dblock/frontrun-rb/blob/master/CHANGELOG.md',
    'rubygems_mfa_required' => 'true',
    'source_code_uri' => 'https://github.com/dblock/frontrun-rb'
  }
end
