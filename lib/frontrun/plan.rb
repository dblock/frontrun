# frozen_string_literal: true

module Frontrun
  # The data, the changes, and the ranking for one run or listing.
  class Plan
    attr_reader :config, :store, :changes, :ranker, :framework

    def self.load(config, framework:, seed: 0)
      store = Store.new(config.data_path)
      changes = Changes.new(config: config, store: store, git: Git.new(config.root), framework: framework)
      ranker = Ranker.new(history: store.history, changes: changes, failed_runs: config.failed_runs, seed: seed)
      new(config: config, store: store, changes: changes, ranker: ranker, framework: framework)
    end

    def initialize(config:, store:, changes:, ranker:, framework:)
      @config = config
      @store = store
      @changes = changes
      @ranker = ranker
      @framework = framework
    end

    # Whether there is any data to order by.
    def data?
      !store.history.empty? || store.baseline_problem.nil?
    end

    # Why `--only` and `FRONTRUN_ONLY` pick every test, or nil.
    def full_reason
      changes.full_reason
    end
  end
end
