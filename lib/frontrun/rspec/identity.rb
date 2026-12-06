# frozen_string_literal: true

module Frontrun
  module RSpec
    # Names each RSpec example by its file and full description, with a counter for duplicates.
    class Identity
      Entry = Struct.new(:key, :file, :id)

      def initialize(groups)
        @entries = {}.compare_by_identity
        counts = Hash.new(0)
        groups.each do |group|
          group.descendants.each do |descendant|
            descendant.examples.each { |example| add(example, counts) }
          end
        end
      end

      def [](example)
        @entries[example]
      end

      def entries
        @entries.values
      end

      private

      def add(example, counts)
        file = example.metadata[:rerun_file_path].to_s.delete_prefix('./')
        name = "#{file} #{example.metadata[:full_description]}"
        count = counts[name] += 1
        key = count == 1 ? name : "#{name} (#{count})"
        @entries[example] = Entry.new(key, file, example.id.delete_prefix('./'))
      end
    end
  end
end
