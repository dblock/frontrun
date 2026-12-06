# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'open3'
require 'rbconfig'
require 'tmpdir'

module Bench
  # A generated project in its own Git repository. Each library file has a few methods, and each test calls a few
  # methods picked by a seeded generator, so the coverage map spreads tests across files like a real suite.
  class Project
    ROOT = File.expand_path('..', __dir__)
    METHODS = 10
    CALLS = 3
    TESTS_PER_FILE = 10
    EDITS = 3

    attr_reader :dir, :framework, :size

    def initialize(framework:, size:, seed:)
      @framework = framework
      @size = size
      @random = Random.new(seed)
      @dir = File.realpath(Dir.mktmpdir("frontrun-bench-#{framework}-#{size}"))
      @units = [size / METHODS, 1].max
      @calls = Array.new(size) { Array.new(CALLS) { [@random.rand(@units), @random.rand(METHODS)] }.uniq }
      generate
      git('init', '--quiet', '--initial-branch=master')
      git('add', '--all')
      git('-c', 'user.name=Frontrun', '-c', 'user.email=frontrun@example.com', 'commit', '--quiet', '-m', 'Generate.')
    end

    def remove
      FileUtils.rm_rf(dir)
    end

    def path(file)
      File.join(dir, file)
    end

    # Changes a few methods that tests call, without changing what they return.
    def edit
      @edited = @calls.flatten(1).uniq.sample(EDITS, random: @random)
      @edited.group_by(&:first).each do |unit, methods|
        file = path("lib/unit#{unit}.rb")
        source = File.read(file)
        methods.map(&:last).each { |method| source = source.sub("value + #{method}\n", "value + (#{method})\n") }
        File.write(file, source)
      end
    end

    # The keys of the tests that call an edited method.
    def affected
      edited = @edited.to_set
      @calls.each_index.select { |test| @calls[test].any? { |call| edited.include?(call) } }.map { |test| key(test) }
    end

    def key(test)
      file = test / TESTS_PER_FILE
      return "TestFile#{file}#test_#{test}" if framework == 'minitest'

      "spec/file#{file}_spec.rb File #{file} test #{test}"
    end

    # Runs the suite in a subprocess, and fails unless every test passes.
    def run(env = {})
      out, err, status = Open3.capture3(self.class.env.merge(env), *command, chdir: dir)
      raise "#{framework} failed in #{dir}:\n#{out}#{err}" unless status.success?

      out + err
    end

    def command
      return [RbConfig.ruby, Gem.bin_path('rspec-core', 'rspec')] if framework == 'rspec'

      [RbConfig.ruby, '-Ilib', '-Itest', '-e', 'Dir["test/**/*_test.rb"].sort.each { |file| require File.expand_path(file) }']
    end

    def baseline
      JSON.parse(File.read(path('tmp/frontrun/baseline.json')))
    end

    def self.env
      {
        'BUNDLE_GEMFILE' => File.join(ROOT, 'Gemfile'), 'RUBYOPT' => '-rbundler/setup',
        'FRONTRUN' => nil, 'FRONTRUN_RECORD' => nil, 'FRONTRUN_DIR' => nil, 'FRONTRUN_CONFIG' => nil,
        'FRONTRUN_FAILED_RUNS' => nil, 'FRONTRUN_ONLY' => nil, 'TEST_ENV_NUMBER' => nil, 'PARALLEL_TEST_GROUPS' => nil
      }
    end

    private

    def git(*args)
      _, err, status = Open3.capture3('git', *args, chdir: dir)
      raise "git #{args.join(' ')} failed: #{err}" unless status.success?
    end

    def write(file, content)
      FileUtils.mkdir_p(File.dirname(path(file)))
      File.write(path(file), content)
    end

    def generate
      write('.gitignore', "/tmp/\n")
      @units.times { |unit| write("lib/unit#{unit}.rb", unit_source(unit)) }
      @calls.each_slice(TESTS_PER_FILE).with_index { |tests, file| write_tests(file, tests) }
      helper = "require 'frontrun/#{framework}'\nDir[File.expand_path('../lib/*.rb', __dir__)].each { |file| require file }\n"
      if framework == 'rspec'
        write('spec/spec_helper.rb', "#{helper}RSpec.configure { |config| config.order = :random }\n")
        write('.rspec', "--require spec_helper\n")
      else
        write('test/test_helper.rb', "require 'minitest/autorun'\n#{helper}")
      end
    end

    def unit_source(unit)
      methods = Array.new(METHODS) { |method| "  def self.m#{method}(value)\n    value + #{method}\n  end\n" }
      "module Unit#{unit}\n#{methods.join("\n")}end\n"
    end

    def write_tests(file, tests)
      first = file * TESTS_PER_FILE
      if framework == 'rspec'
        examples = tests.each_with_index.map do |calls, index|
          checks = calls.map { |unit, method| "    expect(Unit#{unit}.m#{method}(1)).to eq(#{method + 1})\n" }
          "  it 'test #{first + index}' do\n#{checks.join}  end\n"
        end
        write("spec/file#{file}_spec.rb", "RSpec.describe 'File #{file}' do\n#{examples.join("\n")}end\n")
      else
        methods = tests.each_with_index.map do |calls, index|
          checks = calls.map { |unit, method| "    assert_equal(#{method + 1}, Unit#{unit}.m#{method}(1))\n" }
          "  def test_#{first + index}\n#{checks.join}  end\n"
        end
        write("test/file#{file}_test.rb", "require 'test_helper'\n\nclass TestFile#{file} < Minitest::Test\n#{methods.join("\n")}end\n")
      end
    end
  end
end
