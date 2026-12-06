# frozen_string_literal: true

module Frontrun
  module Minitest
    # Orders a Minitest run, records each test, and writes the data when the run ends.
    class Adapter
      # Orders each class's tests.
      module RunnableMethods
        def runnable_methods
          methods = super
          adapter = Adapter.current
          adapter ? adapter.order_methods(self, methods) : methods
        end
      end

      # Orders the classes when Minitest shuffles them.
      module ShuffleOrder
        def shuffle(*)
          shuffled = super
          adapter = Adapter.current
          adapter ? adapter.order_classes(shuffled) : shuffled
        end
      end

      # Hears each test's result and the end of the run.
      class Reporter < ::Minitest::AbstractReporter
        def initialize(adapter)
          super()
          @adapter = adapter
        end

        def record(result)
          @adapter.record(result)
        end

        def report
          @adapter.finish
        end
      end

      class << self
        attr_reader :current

        # A class's test order: Minitest 6 calls it run_order, and Minitest 5 test_order.
        def run_order(klass)
          klass.respond_to?(:run_order) ? klass.run_order : klass.test_order
        end

        def install(config = nil)
          config ||= Frontrun.config
          return unless config.enabled

          @current ||= new(config).tap(&:install)
        rescue Error => e
          Frontrun.warn_once("#{e.message} Keeping Minitest's order.")
          nil
        end
      end

      attr_reader :plan

      def initialize(config)
        @config = config
        @run = Run.new(config: config, framework: 'minitest')
        @identity = Identity.new(config)
        @count = 0
        @passed = true
      end

      def install
        Recorder.start if @config.records?
        ::Minitest.extensions << 'frontrun' unless ::Minitest.extensions.include?('frontrun')
        ::Minitest::Test.singleton_class.prepend(RunnableMethods)
      end

      # Called by Minitest once its options are known and every test file has loaded.
      def init(options)
        plan = load_plan(options[:seed].to_i)
        @plan = plan if plan&.data?
        @selection = Selection.new(plan, @config.only) if plan && @config.only
        Frontrun.warn_once(@selection.summary(@identity.entries)) if @selection
        ::Minitest::Runnable.runnables.extend(ShuffleOrder) if @plan
        @total = @identity.entries.size
        @full = full_run?(options) && (@selection.nil? || !@selection.all_reason.nil?)
        @run.start(full: @full, coverage: serial?)
        ::Minitest.reporter << Reporter.new(self)
      end

      def order_methods(klass, methods)
        methods = select_methods(klass, methods) if @selection && klass.name
        return methods unless @plan && Adapter.run_order(klass) == :random

        methods.sort_by do |name|
          entry = @identity.entry(klass, name)
          @plan.ranker.sort_key(entry.key, entry.file)
        end
      end

      def order_classes(classes)
        classes.sort_by do |klass|
          members = @identity.class_entries(klass).map { |entry| [entry.key, entry.file] }
          @plan.ranker.group_key(klass.name.to_s, members)
        end
      end

      def record(result)
        key = "#{result.klass}##{result.name}"
        file = @config.relative(result.source_location&.first)
        passed = result.passed? || result.skipped?
        @run.covered(key, file)
        @run.result(key, file: file, passed: passed, duration: result.time)
        @count += 1
        @passed &&= passed
      end

      def finish
        @run.finish(complete: @full && @count == @total, passed: @passed)
      end

      private

      # The tests that `FRONTRUN_ONLY` selects.
      def select_methods(klass, methods)
        methods.select do |name|
          entry = @identity.entry(klass, name)
          @selection.include?(entry.key, entry.file)
        end
      end

      def load_plan(seed)
        Plan.load(@config, framework: 'minitest', seed: seed)
      rescue Error => e
        Frontrun.warn_once("#{e.message} Keeping Minitest's order.")
        nil
      end

      # Whether no filter is set and every test file has loaded.
      def full_run?(options)
        return false if options[:include] || options[:filter] || options[:exclude]

        loaded = $LOADED_FEATURES.to_set << File.expand_path($PROGRAM_NAME)
        @config.existing_test_files('minitest').all? { |file| loaded.include?(File.expand_path(file, @config.root)) }
      end

      # Whether tests run one at a time, so that coverage can tell them apart.
      def serial?
        parallel = ::Minitest::Runnable.runnables.any? { |klass| Adapter.run_order(klass) == :parallel && @identity.class_entries(klass).any? }
        Frontrun.warn_once('tests run in parallel, so no coverage is recorded.') if parallel
        !parallel
      end
    end
  end
end
