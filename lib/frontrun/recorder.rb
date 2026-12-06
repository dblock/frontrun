# frozen_string_literal: true

require 'coverage'

module Frontrun
  # Reads Ruby's line counters to find the lines each test runs.
  class Recorder
    # Starts line coverage unless something else, such as SimpleCov, already has.
    def self.start
      Coverage.start(lines: true) unless Coverage.running?
    end

    # Whether the running coverage counts lines.
    def self.lines?
      return false unless Coverage.running?

      sample = Coverage.peek_result.each_value.first
      sample.nil? || sample.is_a?(Array) || (sample.is_a?(Hash) && sample.key?(:lines))
    end

    # The lines whose counts went up between two snapshots, by file.
    def self.lines_between(before, after)
      after.each_with_object({}) do |(file, counts), lines|
        previous = before[file]
        next if counts == previous

        changed = []
        counts.each_with_index do |count, index|
          changed << (index + 1) if count&.positive? && count > (previous&.[](index) || 0)
        end
        lines[file] = changed unless changed.empty?
      end
    end

    def initialize(root:, exclude: [])
      @prefix = File.join(root, '')
      @exclude = exclude.map { |path| File.join(path, '') }
      @paths = {}
    end

    # The line counts of the project's files, by path relative to the root.
    def snapshot
      Coverage.peek_result.each_with_object({}) do |(file, data), counts|
        path = relative(file)
        next unless path

        lines = data.is_a?(Hash) ? data[:lines] : data
        counts[path] = lines if lines
      end
    end

    private

    # The path relative to the root, or false outside the root or in an excluded path. Each test takes a snapshot of the same files, so the paths are cached.
    def relative(file)
      @paths.fetch(file) do
        @paths[file] = file.start_with?(@prefix) && @exclude.none? { |path| file.start_with?(path) } && file.delete_prefix(@prefix).freeze
      end
    end
  end
end
