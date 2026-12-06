# frozen_string_literal: true

module Frontrun
  module RSpec
    # Orders an RSpec run, records each example, and writes the data when the run ends.
    class Adapter
      # Delegates to RSpec's own order until there is data to order by.
      class Ordering
        def initialize(adapter, fallback)
          @adapter = adapter
          @fallback = fallback
        end

        def order(items)
          return @fallback.order(items) unless @adapter.plan

          items.sort_by { |item| @adapter.sort_key(item) }
        end
      end

      # Excludes the examples that `FRONTRUN_ONLY` leaves out, by the ID that derived metadata gives each one.
      class Exclusion
        def initialize(adapter)
          @adapter = adapter
        end

        def ===(id)
          !@adapter.selected?(id)
        end

        def inspect
          "tests outside FRONTRUN_ONLY=#{@adapter.scope}"
        end
        alias to_s inspect
      end

      def self.install(rspec = ::RSpec.configuration, config = nil)
        config ||= Frontrun.config
        return unless config.enabled

        new(rspec, config).tap(&:install)
      rescue Error => e
        Frontrun.warn_once("#{e.message} Keeping RSpec's order.")
        nil
      end

      def initialize(rspec, config)
        @rspec = rspec
        @config = config
        @run = Run.new(config: config, framework: 'rspec')
        @group_keys = {}.compare_by_identity
      end

      def install
        Recorder.start if @config.records?
        adapter = self
        @rspec.on_example_group_definition { adapter.install_ordering }
        @rspec.append_before(:suite) { adapter.start }
        @rspec.around { |example| adapter.around(example) }
        install_selection if @config.only
      end

      # Runs only the examples that `FRONTRUN_ONLY` selects, through RSpec's own exclusion filter.
      def install_selection
        @rspec.define_derived_metadata do |metadata|
          metadata[:frontrun] = "#{metadata[:rerun_file_path]}[#{metadata[:scoped_id]}]".delete_prefix('./')
        end
        @rspec.filter_run_excluding(frontrun: Exclusion.new(self))
      end

      def scope
        @config.only
      end

      # Whether `FRONTRUN_ONLY` selects the example with this ID. RSpec asks once every spec file has loaded.
      def selected?(id)
        @selected ||= begin
          selection = Selection.new(loaded_plan, scope) if loaded_plan
          entries = identity.entries
          Frontrun.warn_once(selection.summary(entries)) if selection
          entries.to_h { |entry| [entry.id, selection.nil? || selection.include?(entry.key, entry.file)] }
        end
        @selected.fetch(id, true)
      end

      # Replaces RSpec's random or defined order, and keeps any other order.
      def install_ordering
        registry = @rspec.ordering_registry
        current = registry.fetch(:global)
        return if current.equal?(@ordering)
        return unless current.is_a?(::RSpec::Core::Ordering::Random) || current.is_a?(::RSpec::Core::Ordering::Identity)

        @ordering = Ordering.new(self, current)
        registry.register(:global, @ordering)
      end

      # The plan when there is data to order by, else nil.
      def plan
        return @plan if defined?(@plan)

        @plan = loaded_plan&.data? ? loaded_plan : nil
      end

      # The plan even without data, or nil when it cannot load.
      def loaded_plan
        return @loaded_plan if defined?(@loaded_plan)

        @loaded_plan = Plan.load(@config, framework: 'rspec', seed: @rspec.seed)
      rescue Error => e
        Frontrun.warn_once("#{e.message} Keeping RSpec's order.")
        @loaded_plan = nil
      end

      def identity
        @identity ||= Identity.new(::RSpec.world.example_groups)
      end

      def sort_key(item)
        return group_key(item) if item.is_a?(Class)

        entry = identity[item]
        entry ? plan.ranker.sort_key(entry.key, entry.file) : [5, 0.0, plan.ranker.tiebreak(item.id)]
      end

      def start
        return if @rspec.dry_run?

        @run.start(full: full_run?)
        @rspec.reporter.register_listener(self, :example_finished, :dump_summary)
      end

      def around(example)
        example.run
        entry = identity[example.example]
        @run.covered(entry.key, entry.file) if entry
      end

      def example_finished(notification)
        example = notification.example
        entry = identity[example]
        return unless entry

        result = example.execution_result
        @run.result(entry.key, file: entry.file, passed: result.status != :failed, duration: result.run_time)
      end

      def dump_summary(notification)
        outside = notification.errors_outside_of_examples_count
        complete = @full && notification.examples.size == identity.entries.size && outside.zero?
        @run.finish(complete: complete, passed: notification.failed_examples.empty? && outside.zero?)
      end

      private

      def group_key(group)
        @group_keys[group] ||= begin
          members = group.descendants.flat_map(&:examples).filter_map { |example| identity[example] }
          plan.ranker.group_key(group.id, members.map { |entry| [entry.key, entry.file] })
        end
      end

      # Whether every example of every spec file is about to run.
      def full_run?
        @full = ::RSpec.world.example_count == identity.entries.size && all_files_loaded?
      end

      def all_files_loaded?
        loaded = @rspec.files_to_run.map { |file| File.expand_path(file) }
        (spec_files - loaded).empty?
      end

      # The files RSpec runs when it is given no paths, globbed the way RSpec globs them.
      def spec_files
        path = @rspec.default_path
        pattern = "{#{@rspec.pattern.gsub(/\s*,\s*/, ',')}}"
        glob = @rspec.pattern.match?(%r{\A(\./)?#{Regexp.escape(path)}}) || File.absolute_path?(@rspec.pattern) ? pattern : File.join(path, pattern)
        Dir.glob(glob).map { |file| File.expand_path(file) }
      end
    end
  end
end
