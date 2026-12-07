# frozen_string_literal: true

require 'tmpdir'

RSpec.describe Frontrun::Configuration do
  let(:root) { Dir.mktmpdir('frontrun-config') }

  after { FileUtils.rm_rf(root) }

  def load(env = {})
    described_class.load(root: root, env: env)
  end

  it 'has defaults' do
    config = load
    expect(config).to have_attributes(dir: 'tmp/frontrun', enabled: true, record: true, failed_runs: 1, parallel: false)
    expect(config.data_path).to eq(File.join(File.expand_path(root), 'tmp/frontrun'))
    expect(config.relative_dir).to eq('tmp/frontrun')
    expect(config).to be_records
  end

  it 'reads config/frontrun.yml' do
    FileUtils.mkdir_p(File.join(root, 'config'))
    File.write(File.join(root, 'config/frontrun.yml'), "dir: .cache/frontrun\nfailed_runs: 3\nignore: ['*.txt']\nfull_run: Rakefile\nrecord: false\n")
    config = load
    expect(config).to have_attributes(dir: '.cache/frontrun', failed_runs: 3, ignore: ['*.txt'], full_run: ['Rakefile'], record: false)
  end

  it 'reads an empty config/frontrun.yml' do
    FileUtils.mkdir_p(File.join(root, 'config'))
    File.write(File.join(root, 'config/frontrun.yml'), '')
    expect(load.dir).to eq('tmp/frontrun')
  end

  it 'reads the file FRONTRUN_CONFIG names' do
    File.write(File.join(root, 'frontrun.yml'), "framework: minitest\ntest_files: ['test/**/*_spec.rb']\n")
    config = load('FRONTRUN_CONFIG' => 'frontrun.yml')
    expect(config.framework).to eq('minitest')
    expect(config.test_files).to eq(['test/**/*_spec.rb'])
  end

  it 'runs every test when the configuration file changes' do
    expect(load.file).to eq('config/frontrun.yml')
    expect(load).to be_full_run('config/frontrun.yml')
    expect(load).not_to be_full_run('.frontrun.yml')
    File.write(File.join(root, 'frontrun.yml'), '')
    named = load('FRONTRUN_CONFIG' => 'frontrun.yml')
    expect(named.file).to eq('frontrun.yml')
    expect(named).to be_full_run('frontrun.yml')
    expect(named).not_to be_full_run('config/frontrun.yml')
  end

  it 'keeps the absolute path of a configuration file outside the project' do
    outside = File.join(Dir.mktmpdir('frontrun-outside'), 'frontrun.yml')
    File.write(outside, "failed_runs: 2\n")
    config = load('FRONTRUN_CONFIG' => outside)
    expect(config).to have_attributes(file: outside, failed_runs: 2)
  ensure
    FileUtils.rm_rf(File.dirname(outside))
  end

  it 'fails when FRONTRUN_CONFIG names a missing file' do
    expect { load('FRONTRUN_CONFIG' => 'missing.yml') }.to raise_error(Frontrun::Error, /missing.yml does not exist\./)
  end

  it 'rejects unknown keys' do
    FileUtils.mkdir_p(File.join(root, 'config'))
    File.write(File.join(root, 'config/frontrun.yml'), "colour: blue\n")
    expect { load }.to raise_error(Frontrun::Error, /has an unknown key colour\./)
  end

  it 'rejects a file that is not a mapping' do
    FileUtils.mkdir_p(File.join(root, 'config'))
    File.write(File.join(root, 'config/frontrun.yml'), "- dir\n")
    expect { load }.to raise_error(Frontrun::Error, /must be a mapping\./)
  end

  it 'applies the environment' do
    config = load('FRONTRUN' => 'off', 'FRONTRUN_RECORD' => '0', 'FRONTRUN_DIR' => 'cache', 'FRONTRUN_FAILED_RUNS' => '2',
                  'FRONTRUN_ONLY' => 'affected')
    expect(config).to have_attributes(enabled: false, record: false, dir: 'cache', failed_runs: 2, only: 'affected')
    expect(config).not_to be_records
  end

  it 'treats empty variables as unset' do
    config = load('FRONTRUN' => '', 'FRONTRUN_RECORD' => '', 'FRONTRUN_DIR' => '', 'FRONTRUN_FAILED_RUNS' => '', 'FRONTRUN_CONFIG' => '',
                  'FRONTRUN_ONLY' => '')
    expect(config).to have_attributes(enabled: true, record: true, dir: 'tmp/frontrun', failed_runs: 1, only: nil)
  end

  it 'detects parallel_tests, which turns off writes' do
    expect(load('TEST_ENV_NUMBER' => '')).to have_attributes(parallel: true, writes?: false, records?: false)
    expect(load('PARALLEL_TEST_GROUPS' => '2').parallel).to be(true)
  end

  it 'rejects invalid values' do
    expect { load('FRONTRUN' => 'maybe') }.to raise_error(Frontrun::Error, 'FRONTRUN must be 1 or 0, not "maybe".')
    expect { load('FRONTRUN_ONLY' => 'all') }.to raise_error(Frontrun::Error, 'FRONTRUN_ONLY must be likely or affected, not "all".')
    expect { load('FRONTRUN_FAILED_RUNS' => '0') }.to raise_error(Frontrun::Error, /failed_runs must be a whole number of at least 1/)
    config = described_class.new(root: root)
    expect { config.framework = 'cucumber' }.to raise_error(Frontrun::Error, /framework must be rspec or minitest/)
    expect { config.dir = '' }.to raise_error(Frontrun::Error, 'dir must be a path.')
    expect { config.ignore = [1] }.to raise_error(Frontrun::Error, 'ignore must be a list of globs.')
    expect { config.record = 'sometimes' }.to raise_error(Frontrun::Error, /record must be 1 or 0/)
  end

  it 'accepts booleans and words for flags' do
    config = described_class.new(root: root)
    config.enabled = 'yes'
    config.record = false
    expect(config).to have_attributes(enabled: true, record: false)
  end

  it 'detects the framework' do
    config = described_class.new(root: root)
    expect(config.detect_framework).to be_nil
    expect(config.detect_framework('minitest')).to eq('minitest')
    FileUtils.mkdir_p(File.join(root, 'test'))
    expect(config.detect_framework).to eq('minitest')
    FileUtils.mkdir_p(File.join(root, 'spec'))
    expect(config.detect_framework).to eq('rspec')
    config.framework = :minitest
    expect(config.detect_framework('rspec')).to eq('minitest')
  end

  it 'matches paths' do
    config = described_class.new(root: root)
    expect(config.ignored?('README.md')).to be(true)
    expect(config.ignored?('docs/guide/index.html')).to be(true)
    expect(config.ignored?('tmp/frontrun/history.json')).to be(true)
    expect(config.ignored?('tmp/frontrun')).to be(true)
    expect(config.ignored?('lib/a.rb')).to be(false)
    expect(config.full_run?('Gemfile.lock')).to be(true)
    expect(config.full_run?('frontrun.gemspec')).to be(true)
    expect(config.test_file?('spec/a/b_spec.rb', 'rspec')).to be(true)
    expect(config.test_file?('test/a_test.rb', 'rspec')).to be(false)
    expect(config.test_files('unknown')).to eq([])
  end

  it 'lists existing test files' do
    FileUtils.mkdir_p(File.join(root, 'test/models'))
    File.write(File.join(root, 'test/models/user_test.rb'), '')
    File.write(File.join(root, 'test/a_test.rb'), '')
    expect(described_class.new(root: root).existing_test_files('minitest')).to eq(['test/a_test.rb', 'test/models/user_test.rb'])
  end

  it 'makes paths relative to the root' do
    config = described_class.new(root: root)
    expect(config.relative(File.join(root, 'lib/a.rb'))).to eq('lib/a.rb')
    expect(config.relative('lib/a.rb')).to eq('lib/a.rb')
    expect(config.relative('/elsewhere/a.rb')).to be_nil
    expect(config.relative(nil)).to be_nil
    config.dir = '/var/frontrun'
    expect(config.relative_dir).to be_nil
    expect(config.ignored?('var/frontrun/x')).to be(false)
  end
end
