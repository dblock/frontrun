# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rspec/core/rake_task'
require 'rubocop/rake_task'
require 'ruby-gem-release/workflow/ruby_gem'
require 'ruby-gem-release/changelog'

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

desc 'Run the benchmarks. Set BENCH_PROFILE=quick for the short profile.'
task :bench do
  ruby 'bench/bench.rb'
end

# Releases run only through the Release workflow, never from a laptop.
%w[release release:rubygem_push release:source_control_push].each do |name|
  Rake::Task[name].clear
  desc "#{name} is disabled."
  task(name) { abort "#{name} is disabled; releases run through GitHub Actions." }
end

RubyGemRelease::Workflow::RubyGem.new(
  version: RubyGemRelease::Version::RubyConstant.new(path: 'lib/frontrun/version.rb', constant: 'VERSION'),
  changelog: RubyGemRelease::Changelog::Intridea.new
).install_tasks

task default: %i[spec rubocop]
