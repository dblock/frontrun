# frozen_string_literal: true

require 'json'
require 'optparse'
require 'rbconfig'
require 'tmpdir'
require_relative '../frontrun'

module Frontrun
  # The `frontrun` command: `list` prints tests in tier order, and `status` describes the data.
  class CLI
    USAGE = <<~TEXT
      Usage: frontrun list [--only likely] [--include-failed] [--format files|tests] [--explain]
             frontrun status
             frontrun --version
    TEXT

    Item = Struct.new(:id, :tier, :sort_key)

    def initialize(argv, out: $stdout, err: $stderr, env: ENV, root: Dir.pwd)
      @argv = argv.dup
      @out = out
      @err = err
      @env = env
      @root = root
    end

    # Runs the command and returns the exit status.
    def run
      case (command = @argv.shift)
      when 'list' then list
      when 'status' then status
      when '--version', '-v' then print_version
      when '--help', '-h' then print_usage(@out, 0)
      when nil then print_usage(@err, 2)
      else fail_with("unknown command #{command}.", 2)
      end
    rescue OptionParser::ParseError => e
      fail_with("#{e.message}.", 2)
    rescue Error => e
      fail_with(e.message, 1)
    end

    private

    def list
      options = parse_list_options
      config = Configuration.load(root: @root, env: @env)
      plan = load_plan(config)
      items = options[:format] == 'tests' ? test_items(plan) : file_items(plan)
      items = select(items, plan, options)
      items.sort_by(&:sort_key).each do |item|
        @out.puts item.id
        @err.puts "#{item.tier}  #{item.id}  #{plan.ranker.reason(item.tier)}" if options[:explain]
      end
      0
    end

    def parse_list_options
      options = { format: 'files' }
      OptionParser.new do |parser|
        parser.on('--only SCOPE', ['likely']) { |value| options[:only] = value }
        parser.on('--include-failed') { options[:include_failed] = true }
        parser.on('--format FORMAT', %w[files tests]) { |value| options[:format] = value }
        parser.on('--explain') { options[:explain] = true }
      end.parse!(@argv)
      raise OptionParser::NeedlessArgument, @argv.first if @argv.any?
      raise Error, '--include-failed needs --only likely.' if options[:include_failed] && !options[:only]

      options
    end

    def select(items, plan, options)
      return items unless options[:only]

      reason = plan.full_reason
      if reason
        @err.puts "frontrun: listing every test because #{reason}."
        return items
      end

      limit = options[:include_failed] ? 4 : 3
      items.select { |item| item.tier <= limit }
    end

    def load_plan(config)
      store = Store.new(config.data_path)
      framework = config.detect_framework(store.baseline.is_a?(Hash) ? store.baseline['framework'] : nil)
      raise Error, 'cannot tell the test framework; set framework in .frontrun.yml.' unless framework

      Plan.load(config, framework: framework)
    end

    # Single tests, listed by loading the suite in a subprocess.
    def test_items(plan)
      list_tests(plan).map do |test|
        key, file, id = test.values_at('key', 'file', 'id')
        Item.new(id, plan.ranker.tier(key, file), plan.ranker.sort_key(key, file, id))
      end
    end

    # Test files, each ranked by its best test.
    def file_items(plan)
      config = plan.config
      members = known_tests(plan)
      files = (config.existing_test_files(plan.framework) + members.keys + plan.changes.test_files.to_a).uniq
      files.select { |file| File.file?(File.join(config.root, file)) }.map do |file|
        tests = members.fetch(file, [])
        sort_key = plan.ranker.group_key(file, tests.map { |key| [key, file] }, file)
        Item.new(file, sort_key.first, sort_key)
      end
    end

    def known_tests(plan)
      tests = Hash.new { |hash, file| hash[file] = [] }
      [plan.store.history, plan.store.baseline_problem ? {} : plan.store.coverage].each do |data|
        data.each { |key, entry| tests[entry['file']] << key if entry['file'] }
      end
      tests.transform_values(&:uniq)
    end

    def list_tests(plan)
      config = plan.config
      Dir.mktmpdir('frontrun') do |dir|
        output = File.join(dir, 'tests.json')
        env = { 'FRONTRUN' => '0', 'FRONTRUN_LIST_OUTPUT' => output }
        script = File.expand_path("#{plan.framework}/list.rb", __dir__)
        command = if plan.framework == 'rspec'
                    [RbConfig.ruby, script]
                  else
                    [RbConfig.ruby, *%w[lib test].flat_map { |path| ['-I', path] }, script, *config.existing_test_files('minitest')]
                  end
        ok = system(env, *command, chdir: config.root, out: :err)
        raise Error, "listing the #{plan.framework} tests failed." unless ok && File.exist?(output)

        JSON.parse(File.read(output))
      end
    end

    def status
      raise OptionParser::NeedlessArgument, @argv.first if @argv.any?

      config = Configuration.load(root: @root, env: @env)
      plan = load_plan(config)
      @out.puts "Data: #{config.relative_dir || config.data_path}."
      @out.puts "Framework: #{plan.framework}."
      @out.puts "Baseline: #{baseline_text(plan.store)}."
      @out.puts "History: #{history_text(plan)}."
      @out.puts "Changes: #{changes_text(plan.changes)}." unless plan.changes.problem
      reason = plan.full_reason
      @out.puts(reason ? "Likely: every test, because #{reason}." : 'Likely: tests in tiers 1 to 3.')
      0
    end

    def baseline_text(store)
      problem = store.baseline_problem
      return "none, because #{problem}" if problem

      data = store.baseline
      "#{data['sha'].to_s[0, 12]} from #{data['time']} with Ruby #{data['ruby']}, #{count(data['tests'], 'test')}"
    end

    def history_text(plan)
      history = plan.store.history
      failed = history.count { |key, _| plan.ranker.failed?(key) }
      "#{count(history.size, 'test')}, #{failed} failed recently"
    end

    def changes_text(changes)
      "#{count(changes.paths.size, 'file')} changed, #{count(changes.affected.size, 'test')} cover changed lines, " \
        "#{count(changes.test_files.size, 'test file')} changed"
    end

    def count(number, noun)
      "#{number} #{noun}#{'s' unless number == 1}"
    end

    def print_version
      @out.puts VERSION
      0
    end

    def print_usage(io, code)
      io.puts USAGE
      code
    end

    def fail_with(message, code)
      @err.puts "frontrun: #{message}"
      code
    end
  end
end
