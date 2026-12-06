# frozen_string_literal: true

require 'zlib'

module Frontrun
  # Puts each test in a tier, and orders tests and groups of tests.
  class Ranker
    REASONS = {
      1 => 'covers a changed line and failed recently',
      2 => 'is in a new or changed test file',
      3 => 'covers a changed line',
      4 => 'failed recently',
      5 => 'no reason to run early'
    }.freeze

    attr_reader :seed

    def initialize(history:, changes:, failed_runs:, seed: 0)
      @history = history
      @changes = changes
      @failed_runs = failed_runs
      @seed = seed
    end

    def tier(key, file)
      affected = key && @changes.affected.include?(key)
      failed = failed?(key)
      return 1 if affected && failed
      return 2 if file && @changes.test_files.include?(file)
      return 3 if affected
      return 4 if failed

      5
    end

    def reason(tier)
      REASONS.fetch(tier)
    end

    def failed?(key)
      entry = @history[key]
      entry ? Array(entry['passed']).last(@failed_runs).include?(false) : false
    end

    def duration(key)
      @history.dig(key, 'duration').to_f
    end

    # Orders a test by tier, then duration, then the seed.
    def sort_key(key, file, id = key)
      [tier(key, file), duration(key), tiebreak(id)]
    end

    # Orders a group by its best tier, then its total duration, then the seed.
    def group_key(id, members, file = nil)
      best = members.map { |key, member_file| tier(key, member_file) }.min || tier(nil, file)
      [best, members.sum { |key, _| duration(key) }, tiebreak(id)]
    end

    def tiebreak(id)
      Zlib.crc32("#{seed}:#{id}")
    end
  end
end
