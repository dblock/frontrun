# frozen_string_literal: true

module Frontrun
  # The tests that `--only` and `FRONTRUN_ONLY` pick: likely is tiers 1 to 4, and affected is tiers 1 to 3.
  class Selection
    LIMITS = { 'likely' => 4, 'affected' => 3 }.freeze
    SCOPES = LIMITS.keys.freeze

    attr_reader :plan, :scope

    def initialize(plan, scope)
      @plan = plan
      @scope = scope
      @limit = LIMITS.fetch(scope)
    end

    # Why every test runs, or nil when the changes pick the tests.
    def all_reason
      plan.full_reason
    end

    def include?(key, file)
      return true if all_reason

      plan.ranker.tier(key, file) <= @limit
    end

    # What runs, as in "running 3 of 10 tests: 2 cover changed lines, 1 failed recently."
    def summary(entries)
      return "running every test because #{all_reason}." if all_reason

      tiers = entries.map { |entry| plan.ranker.tier(entry.key, entry.file) }.select { |tier| tier <= @limit }
      return 'no tests cover the changes.' if tiers.empty?

      "running #{tiers.size} of #{entries.size} tests: #{reasons(tiers).join(', ')}."
    end

    private

    def reasons(tiers)
      lines = tiers.count { |tier| [1, 3].include?(tier) }
      files = tiers.count(2)
      failed = tiers.count(4)
      reasons = []
      reasons << (lines == 1 ? '1 covers a changed line' : "#{lines} cover changed lines") if lines.positive?
      reasons << (files == 1 ? '1 is in a changed test file' : "#{files} are in changed test files") if files.positive?
      reasons << "#{failed} failed recently" if failed.positive?
      reasons
    end
  end
end
