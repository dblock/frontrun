# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'time'
require 'zlib'

module Frontrun
  # Reads and writes the data directory: the baseline, the coverage map, and the history.
  class Store
    FORMAT = 1
    HISTORY_SIZE = 10

    attr_reader :path

    # The Ruby minor version that a coverage map must match, such as 4.0.
    def self.ruby_series(version)
      version.to_s[/\A\d+\.\d+/]
    end

    def initialize(path)
      @path = path
    end

    # The baseline metadata, or nil.
    def baseline
      return @baseline if defined?(@baseline)

      @baseline = read_json('baseline.json')
    end

    # Why the baseline cannot be used, or nil when it can.
    def baseline_problem
      data = baseline
      return 'there is no baseline yet' unless data.is_a?(Hash)
      return 'the baseline has another data format' unless data['format'] == FORMAT
      return "the baseline was recorded with Ruby #{data['ruby']}" unless Store.ruby_series(data['ruby']) == Store.ruby_series(RUBY_VERSION)
      return 'the coverage map is missing' unless coverage.is_a?(Hash)

      nil
    end

    # The tests of the coverage map, each with its file and the lines it ran.
    def coverage
      return @coverage if defined?(@coverage)

      file = File.join(path, 'coverage.json.gz')
      @coverage = File.exist?(file) ? JSON.parse(Zlib::GzipReader.open(file, &:read)) : nil
    rescue JSON::ParserError, Zlib::Error
      @coverage = nil
    end

    # Each test's recent results, oldest first, its last duration, and its file.
    def history
      @history ||= begin
        data = read_json('history.json')
        data.is_a?(Hash) ? data : {}
      end
    end

    # Writes the coverage map, then the baseline that points at it.
    def write_baseline(sha:, framework:, tests:)
      FileUtils.mkdir_p(path)
      atomic('coverage.json.gz') do |io|
        gzip = Zlib::GzipWriter.new(io)
        gzip.write(JSON.generate(tests))
        gzip.finish
      end
      @coverage = tests
      @baseline = {
        'format' => FORMAT, 'sha' => sha, 'time' => Time.now.utc.iso8601, 'ruby' => RUBY_VERSION,
        'framework' => framework, 'tests' => tests.size
      }
      atomic('baseline.json') { |io| io.write(JSON.pretty_generate(@baseline)) }
    end

    # Adds results to the history, and forgets tests not in `keep` when given.
    def update_history(results, keep: nil)
      history = self.history.dup
      history.select! { |key, _| keep.include?(key) } if keep
      results.each do |key, result|
        entry = history[key] || {}
        passed = (Array(entry['passed']) + [result[:passed]]).last(HISTORY_SIZE)
        history[key] = { 'file' => result[:file], 'passed' => passed, 'duration' => result[:duration].to_f.round(6) }
      end
      FileUtils.mkdir_p(path)
      atomic('history.json') { |io| io.write(JSON.generate(history)) }
      @history = history
    end

    private

    def read_json(name)
      file = File.join(path, name)
      JSON.parse(File.read(file)) if File.exist?(file)
    rescue JSON::ParserError
      nil
    end

    def atomic(name, &)
      target = File.join(path, name)
      temp = "#{target}.#{Process.pid}.tmp"
      File.open(temp, 'wb', &)
      File.rename(temp, target)
    ensure
      FileUtils.rm_f(temp) if temp
    end
  end
end
