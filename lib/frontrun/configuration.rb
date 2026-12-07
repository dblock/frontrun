# frozen_string_literal: true

require 'yaml'

module Frontrun
  # Settings from `config/frontrun.yml`, the environment, and `Frontrun.configure`.
  class Configuration
    FRAMEWORKS = %w[rspec minitest].freeze
    KEYS = %w[dir record failed_runs ignore full_run framework test_files].freeze
    TRUE_VALUES = %w[1 true yes on].freeze
    FALSE_VALUES = %w[0 false no off].freeze
    DEFAULT_TEST_FILES = { 'rspec' => ['spec/**/*_spec.rb'], 'minitest' => ['test/**/*_test.rb'] }.freeze
    DEFAULT_IGNORE = ['**/*.md', 'docs/**/*'].freeze
    DEFAULT_FILE = 'config/frontrun.yml'
    DEFAULT_FULL_RUN = ['Gemfile', 'Gemfile.lock', '*.gemspec', '.rspec'].freeze
    GLOB_FLAGS = File::FNM_PATHNAME | File::FNM_EXTGLOB | File::FNM_DOTMATCH

    attr_reader :root, :file, :dir, :enabled, :record, :failed_runs, :ignore, :full_run, :framework, :only
    attr_accessor :parallel

    # Loads `config/frontrun.yml`, or the file `FRONTRUN_CONFIG` names, then the environment.
    def self.load(root: Dir.pwd, env: ENV)
      named = present(env['FRONTRUN_CONFIG'])
      config = new(root: root, file: named || DEFAULT_FILE)
      path = File.expand_path(config.file, config.root)
      if File.exist?(path)
        config.apply(YAML.safe_load_file(path) || {}, source: config.file)
      elsif named
        raise Error, "#{config.file} does not exist."
      end
      config.apply_env(env)
    end

    def self.present(value)
      value unless value.nil? || value.empty?
    end

    def initialize(root: Dir.pwd, file: DEFAULT_FILE)
      @root = File.expand_path(root)
      @file = relative(file) || File.expand_path(file, @root)
      @dir = 'tmp/frontrun'
      @enabled = true
      @record = true
      @failed_runs = 1
      @ignore = DEFAULT_IGNORE.dup
      @full_run = DEFAULT_FULL_RUN.dup
      @framework = nil
      @test_files = nil
      @parallel = false
      @only = nil
    end

    # Applies settings from a mapping such as `config/frontrun.yml`.
    def apply(hash, source: 'the configuration')
      raise Error, "#{source} must be a mapping." unless hash.is_a?(Hash)

      hash.each do |key, value|
        raise Error, "#{source} has an unknown key #{key}." unless KEYS.include?(key.to_s)

        public_send(:"#{key}=", value)
      end
      self
    end

    # Applies `FRONTRUN`, `FRONTRUN_RECORD`, `FRONTRUN_DIR`, `FRONTRUN_FAILED_RUNS`, and `FRONTRUN_ONLY`, and detects parallel_tests.
    def apply_env(env)
      self.enabled = boolean(env['FRONTRUN'], 'FRONTRUN') if present?(env['FRONTRUN'])
      self.record = boolean(env['FRONTRUN_RECORD'], 'FRONTRUN_RECORD') if present?(env['FRONTRUN_RECORD'])
      self.dir = env['FRONTRUN_DIR'] if present?(env['FRONTRUN_DIR'])
      self.failed_runs = env['FRONTRUN_FAILED_RUNS'] if present?(env['FRONTRUN_FAILED_RUNS'])
      self.only = env['FRONTRUN_ONLY'] if present?(env['FRONTRUN_ONLY'])
      self.parallel = env.key?('TEST_ENV_NUMBER') || env.key?('PARALLEL_TEST_GROUPS')
      self
    end

    def dir=(value)
      raise Error, 'dir must be a path.' unless value.is_a?(String) && !value.empty?

      @dir = value
    end

    def enabled=(value)
      @enabled = flag(value, 'enabled')
    end

    def record=(value)
      @record = flag(value, 'record')
    end

    # Runs only likely or affected tests. Only `FRONTRUN_ONLY` sets it, so that no committed file makes every run partial.
    def only=(value)
      raise Error, "FRONTRUN_ONLY must be #{Selection::SCOPES.join(' or ')}, not #{value.inspect}." unless Selection::SCOPES.include?(value)

      @only = value
    end

    def failed_runs=(value)
      number = Integer(value, exception: false)
      raise Error, "failed_runs must be a whole number of at least 1, not #{value.inspect}." unless number&.positive?

      @failed_runs = number
    end

    def ignore=(value)
      @ignore = globs(value, 'ignore')
    end

    def full_run=(value)
      @full_run = globs(value, 'full_run')
    end

    def framework=(value)
      raise Error, "framework must be rspec or minitest, not #{value.inspect}." unless value.nil? || FRAMEWORKS.include?(value.to_s)

      @framework = value&.to_s
    end

    def test_files=(value)
      @test_files = value.nil? ? nil : globs(value, 'test_files')
    end

    # The test file globs of a framework.
    def test_files(framework = self.framework)
      @test_files || DEFAULT_TEST_FILES.fetch(framework.to_s, [])
    end

    # The absolute path of the data directory.
    def data_path
      File.expand_path(dir, root)
    end

    # The data directory relative to the root, for Git path filters.
    def relative_dir
      relative(data_path)
    end

    # Whether this process may write data.
    def writes?
      !parallel
    end

    # Whether this process records coverage.
    def records?
      enabled && record && writes?
    end

    # The framework set in configuration, else the one whose test directory exists.
    def detect_framework(recorded = nil)
      framework || recorded || if File.directory?(File.join(root, 'spec'))
                                 'rspec'
                               elsif File.directory?(File.join(root, 'test'))
                                 'minitest'
                               end
    end

    def ignored?(path)
      under_data?(path) || match?(ignore, path)
    end

    # Whether a change to the path means every test, as for the configuration file itself.
    def full_run?(path)
      path == file || match?(full_run, path)
    end

    def test_file?(path, framework = self.framework)
      match?(test_files(framework), path)
    end

    # Test files that exist, relative to the root.
    def existing_test_files(framework = self.framework)
      test_files(framework).flat_map { |glob| Dir.glob(glob, base: root) }.uniq.sort
    end

    # A path relative to the root, or nil outside it.
    def relative(path)
      return unless path

      absolute = File.expand_path(path, root)
      prefix = File.join(root, '')
      return absolute.delete_prefix(prefix) if absolute.start_with?(prefix)

      nil
    end

    private

    def under_data?(path)
      dir = relative_dir
      dir && (path == dir || path.start_with?(File.join(dir, '')))
    end

    def match?(globs, path)
      globs.any? { |glob| File.fnmatch?(glob, path, GLOB_FLAGS) }
    end

    def present?(value)
      !value.nil? && !value.empty?
    end

    def boolean(value, name)
      text = value.to_s.downcase
      return true if TRUE_VALUES.include?(text)
      return false if FALSE_VALUES.include?(text)

      raise Error, "#{name} must be 1 or 0, not #{value.inspect}."
    end

    def flag(value, name)
      return value if [true, false].include?(value)

      boolean(value, name)
    end

    def globs(value, name)
      list = Array(value)
      raise Error, "#{name} must be a list of globs." unless list.all? { |glob| glob.is_a?(String) && !glob.empty? }

      list
    end
  end
end
