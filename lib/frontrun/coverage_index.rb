# frozen_string_literal: true

module Frontrun
  # Finds the tests that ran a line of a file, from a coverage map.
  class CoverageIndex
    def initialize(coverage)
      @files = Hash.new { |hash, path| hash[path] = Hash.new { |lines, line| lines[line] = [] } }
      (coverage || {}).each do |key, test|
        test.fetch('lines', {}).each do |path, lines|
          lines.each { |line| @files[path][line] << key }
        end
      end
    end

    def file?(path)
      @files.key?(path)
    end

    # The tests that ran any of the lines.
    def keys(path, lines)
      return [] unless file?(path)

      lines.flat_map { |line| @files[path].fetch(line, []) }.uniq
    end
  end
end
