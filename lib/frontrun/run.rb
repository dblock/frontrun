# frozen_string_literal: true

module Frontrun
  # Collects one run's results and coverage, and writes them when it ends.
  class Run
    attr_reader :config, :framework, :store

    def initialize(config:, framework:, git: Git.new(config.root))
      @config = config
      @framework = framework
      @git = git
      @store = Store.new(config.data_path)
      @results = {}
      @coverage = {}
      @recording = false
    end

    # Starts recording coverage when this is a full run on a clean commit.
    def start(full:, coverage: true)
      @recording = false
      return unless full && coverage && config.records?
      return Frontrun.warn_once('coverage does not count lines, so no coverage is recorded.') unless Recorder.lines?
      return Frontrun.warn_once('the working tree has changes, so no coverage is recorded.') unless clean?

      @head = @git.head
      @recorder = Recorder.new(root: config.root, exclude: [config.data_path, File.join(config.root, 'vendor')])
      @snapshot = @recorder.snapshot
      @recording = true
    end

    def recording?
      @recording
    end

    # Assigns the lines run since the previous test to this one.
    def covered(key, file)
      return unless @recording

      current = @recorder.snapshot
      @coverage[key] = { 'file' => file, 'lines' => Recorder.lines_between(@snapshot, current) }
      @snapshot = current
    end

    def result(key, file:, passed:, duration:)
      @results[key] = { file: file, passed: passed, duration: duration }
    end

    # Updates the history, and the baseline after a complete passing run.
    def clean?
      @git.available? && @git.clean?(exclude: [config.relative_dir].compact)
    end

    def finish(complete:, passed:)
      return unless config.writes?

      store.update_history(@results, keep: complete ? @results.keys : nil)
      return unless @recording && complete && passed && @git.head == @head

      store.write_baseline(sha: @head, framework: framework, tests: @coverage)
    end
  end
end
