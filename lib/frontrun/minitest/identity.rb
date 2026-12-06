# frozen_string_literal: true

module Frontrun
  module Minitest
    # Names each Minitest test `Class#method`, with its file and a `file:method` ID.
    class Identity
      Entry = Struct.new(:key, :file, :id)

      def initialize(config)
        @config = config
        @entries = {}
      end

      # The tests of every loaded class that has a name.
      def entries
        ::Minitest::Runnable.runnables.flat_map { |klass| class_entries(klass) }
      end

      def class_entries(klass)
        return [] unless klass.name && klass.respond_to?(:methods_matching)

        klass.methods_matching(/\Atest_/).map { |name| entry(klass, name) }
      end

      def entry(klass, name)
        @entries[[klass, name]] ||= begin
          file = @config.relative(klass.instance_method(name).source_location&.first)
          Entry.new("#{klass.name}##{name}", file, file && "#{file}:#{name}")
        end
      end
    end
  end
end
