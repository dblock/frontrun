# frozen_string_literal: true

module Frontrun
  # The changes since the baseline: tests that ran changed lines, changed test files, and changes no test maps.
  class Changes
    BLANK_OR_COMMENT = /\A\s*(#.*)?\z/

    attr_reader :affected, :test_files, :unmapped, :problem, :paths

    def initialize(config:, store:, git:, framework:)
      @config = config
      @framework = framework
      @affected = Set.new
      @test_files = Set.new
      @unmapped = {}
      @paths = []
      @problem = find_problem(store, git)
      return if @problem

      @index = CoverageIndex.new(store.coverage)
      git.diff(store.baseline['sha']).each { |diff| add_diff(diff) }
      git.untracked.each { |path| add_new(path) }
    end

    # Why the changes cannot select tests, or nil when they can.
    def full_reason
      return problem if problem
      return if unmapped.empty?

      path, reason = unmapped.first
      "#{path} #{reason}"
    end

    private

    def find_problem(store, git)
      problem = store.baseline_problem
      return problem if problem
      return 'Git is not available' unless git.available?

      sha = store.baseline['sha'].to_s
      "the baseline commit #{sha[0, 12]} is not available" unless git.ensure_commit(sha)
    end

    def add_diff(diff)
      return unless tracked?(diff.path)
      return if test_file?(diff.path)
      return @unmapped[diff.path] ||= 'is not a Ruby file' unless diff.path.end_with?('.rb')
      return @unmapped[diff.path] ||= 'is new' if diff.status == :added

      diff.hunks.each { |hunk| add_hunk(diff.path, hunk) }
    end

    def add_new(path)
      return unless tracked?(path)
      return if test_file?(path)

      @unmapped[path] ||= 'is new'
    end

    # Records a changed path, and whether it still needs mapping.
    def tracked?(path)
      return false if @config.ignored?(path)

      @paths << path
      return true unless @config.full_run?(path)

      @unmapped[path] ||= 'always means a full run'
      false
    end

    def test_file?(path)
      return false unless @config.test_file?(path, @framework)

      @test_files << path
    end

    def add_hunk(path, hunk)
      return if (hunk.removed + hunk.added).all? { |line| line.match?(BLANK_OR_COMMENT) }

      lines = if hunk.old_count.zero?
                [hunk.old_start, hunk.old_start + 1]
              else
                (hunk.old_start...(hunk.old_start + hunk.old_count)).to_a
              end
      keys = @index.keys(path, lines)
      return @affected.merge(keys) if keys.any?

      @unmapped[path] ||= "changes line #{[lines.first, 1].max}, which no test runs"
    end
  end
end
