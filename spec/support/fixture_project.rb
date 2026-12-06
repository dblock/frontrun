# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'rbconfig'
require 'tmpdir'

# A copy of a fixture project in its own Git repository, with helpers that run it in subprocesses.
class FixtureProject
  ROOT = File.expand_path('../..', __dir__)
  Result = Struct.new(:out, :err, :status) do
    def success?
      status.success?
    end
  end

  attr_reader :dir

  # Copies spec/fixtures/<name>, or another folder of this repository with source:.
  def initialize(name, source: 'spec/fixtures')
    @dir = File.realpath(Dir.mktmpdir('frontrun-fixture'))
    FileUtils.cp_r(File.join(ROOT, source, name, '.'), dir)
    FileUtils.rm_rf([path('tmp'), path('Gemfile.lock')])
    git('init', '--quiet', '--initial-branch=master')
    commit('Initial commit.')
  end

  def remove
    FileUtils.rm_rf(dir)
  end

  def path(file)
    File.join(dir, file)
  end

  def read(file)
    File.read(path(file))
  end

  def write(file, content)
    FileUtils.mkdir_p(File.dirname(path(file)))
    File.write(path(file), content)
  end

  def edit(file)
    write(file, yield(read(file)))
  end

  def git(*args)
    out, err, status = Open3.capture3('git', *args, chdir: dir)
    raise "git #{args.join(' ')} failed: #{err}" unless status.success?

    out
  end

  def commit(message = 'Change.')
    git('add', '--all')
    git('-c', 'user.name=Frontrun', '-c', 'user.email=frontrun@example.com', 'commit', '--quiet', '--allow-empty', '-m', message)
  end

  def head
    git('rev-parse', 'HEAD').strip
  end

  def rspec(*, env: {})
    run(RbConfig.ruby, Gem.bin_path('rspec-core', 'rspec'), *, env: env)
  end

  def minitest(*, files: nil, env: {})
    load = files ? "#{files.inspect}.each" : 'Dir["test/**/*_test.rb"].sort.each'
    run(RbConfig.ruby, '-Ilib', '-Itest', '-e', "#{load} { |file| require File.expand_path(file) }", '--', *, env: env)
  end

  def frontrun(*, env: {})
    run(RbConfig.ruby, File.join(ROOT, 'exe/frontrun'), *, env: env)
  end

  def run(*command, env: {})
    Result.new(*Open3.capture3(self.class.env.merge(env), *command, chdir: dir))
  end

  def baseline
    JSON.parse(read('tmp/frontrun/baseline.json'))
  end

  def history
    JSON.parse(read('tmp/frontrun/history.json'))
  end

  def coverage
    JSON.parse(Zlib::GzipReader.open(path('tmp/frontrun/coverage.json.gz'), &:read))
  end

  def self.env
    {
      'BUNDLE_GEMFILE' => File.join(ROOT, 'Gemfile'),
      'RUBYOPT' => "-rbundler/setup -r#{File.join(ROOT, 'spec/support/subprocess_coverage.rb')}",
      'FRONTRUN' => nil, 'FRONTRUN_RECORD' => nil, 'FRONTRUN_DIR' => nil, 'FRONTRUN_CONFIG' => nil,
      'FRONTRUN_FAILED_RUNS' => nil, 'FRONTRUN_ONLY' => nil, 'TEST_ENV_NUMBER' => nil, 'PARALLEL_TEST_GROUPS' => nil, 'FAIL' => nil
    }
  end
end
