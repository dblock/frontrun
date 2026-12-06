# frozen_string_literal: true

# Times Frontrun on generated projects: each phase in this process, and whole RSpec and Minitest runs in subprocesses.
# Run with `bundle exec rake bench`, or `BENCH_PROFILE=quick bundle exec rake bench` for the profile CI runs.

require 'benchmark/ips'
require 'coverage'
require 'frontrun'
require_relative 'project'

module Bench
  PROFILES = {
    'full' => { sizes: [100, 1_000, 5_000], warmup: 1, time: 5 },
    'quick' => { sizes: [100, 1_000], warmup: 0.2, time: 1 }
  }.freeze
  SEED = 42
  Row = Struct.new(:framework, :tests, :label, :ips, :error, :iterations)

  # Runs every benchmark of a profile and prints a Markdown table.
  class Runner
    def initialize(profile)
      @profile = PROFILES.fetch(profile) { abort "BENCH_PROFILE must be #{PROFILES.keys.join(' or ')}." }
      @rows = []
    end

    def run
      Coverage.start(lines: true)
      @profile[:sizes].each do |size|
        %w[rspec minitest].each { |framework| measure(framework, size) }
      end
      table
    end

    private

    def measure(framework, size)
      project = Project.new(framework: framework, size: size, seed: SEED)
      runs(project)
      project.edit
      phases(project) if framework == 'rspec'
      selected_runs(project)
    ensure
      project&.remove
    end

    # Whole runs on a clean tree: without Frontrun, and recording a baseline.
    def runs(project)
      project.run('FRONTRUN' => '0')
      project.run
      check(project.baseline['tests'] == project.size, "the baseline has #{project.baseline['tests']} tests")
      report(project, 'run without Frontrun') { project.run('FRONTRUN' => '0') }
      report(project, 'run, recording a baseline') { project.run }
    end

    # Whole runs after the edit: ordering every test, and only the affected ones.
    def selected_runs(project)
      out = project.run('FRONTRUN_ONLY' => 'affected')
      count = project.affected.size
      check(out.include?("running #{count} of #{project.size} tests"), "FRONTRUN_ONLY did not run #{count} tests:\n#{out}")
      report(project, 'run, ordering by the changes') { project.run }
      report(project, 'run with FRONTRUN_ONLY=affected') { project.run('FRONTRUN_ONLY' => 'affected') }
    end

    # Each phase in this process, against the generated project.
    def phases(project)
      config = Frontrun::Configuration.load(root: project.dir, env: {})
      plan = Frontrun::Plan.load(config, framework: 'rspec')
      check(plan.full_reason.nil?, "the plan runs every test because #{plan.full_reason}")
      check(plan.changes.affected.sort == project.affected.sort, 'the plan found other affected tests')
      load_phases(project, config, plan)
      record(project)
      write_phase(project, plan.store.coverage)
    end

    # Reading the data, finding the changes, and ranking the tests.
    def load_phases(project, config, plan)
      coverage = plan.store.coverage
      report(project, 'read the data') { Frontrun::Store.new(config.data_path).tap(&:coverage).history }
      report(project, 'index the coverage map') { Frontrun::CoverageIndex.new(coverage) }
      report(project, 'load the plan, with git diff') { Frontrun::Plan.load(config, framework: 'rspec').changes.affected }
      report(project, 'rank every test') { coverage.keys.sort_by { |key| plan.ranker.sort_key(key, coverage[key]['file']) } }
    end

    # Writing the compressed coverage map.
    def write_phase(project, coverage)
      Dir.mktmpdir('frontrun-bench-store') do |dir|
        report(project, 'write the baseline') { Frontrun::Store.new(dir).write_baseline(sha: 'a' * 40, framework: 'rspec', tests: coverage) }
      end
    end

    # The work around each test while recording: a snapshot of the counters, and the lines that changed.
    def record(project)
      Dir[project.path('lib/*.rb')].each { |file| load file }
      recorder = Frontrun::Recorder.new(root: project.dir)
      before = recorder.snapshot
      Unit0.m0(1)
      check(Frontrun::Recorder.lines_between(before, recorder.snapshot) == { 'lib/unit0.rb' => [3] }, 'recording missed a line')
      report(project, 'record one test') do
        Unit0.m0(1)
        Frontrun::Recorder.lines_between(before, recorder.snapshot)
      end
    end

    def check(condition, message)
      raise "Benchmark check failed: #{message}." unless condition
    end

    def report(project, label, &)
      warn "#{project.framework} #{project.size}: #{label}"
      report = Benchmark.ips(quiet: true, warmup: @profile[:warmup], time: @profile[:time]) { |job| job.report(label, &) }
      entry = report.entries.first
      @rows << Row.new(project.framework, project.size, label, entry.ips, entry.error_percentage, entry.iterations)
    end

    def table
      lines = ['| Framework | Tests | Benchmark | Time | ± | Runs |', '| --- | ---: | --- | ---: | ---: | ---: |']
      @rows.each do |row|
        lines << "| #{row.framework} | #{row.tests} | #{row.label} | #{duration(1.0 / row.ips)} | #{row.error.round}% | #{row.iterations} |"
      end
      lines.join("\n")
    end

    def duration(seconds)
      return format('%.1f µs', seconds * 1_000_000) if seconds < 0.001
      return format('%.2f ms', seconds * 1_000) if seconds < 1

      format('%.2f s', seconds)
    end
  end
end

result = Bench::Runner.new(ENV.fetch('BENCH_PROFILE', 'full')).run
heading = "Ruby #{RUBY_VERSION} on #{RUBY_PLATFORM}, profile #{ENV.fetch('BENCH_PROFILE', 'full')}."
puts heading, '', result
File.write(ENV['GITHUB_STEP_SUMMARY'], "## Benchmarks\n\n#{heading}\n\n#{result}\n", mode: 'a') if ENV['GITHUB_STEP_SUMMARY']
