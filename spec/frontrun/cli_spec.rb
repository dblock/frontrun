# frozen_string_literal: true

require 'frontrun/cli'
require 'stringio'
require 'tmpdir'

RSpec.describe Frontrun::CLI do
  let(:root) { Dir.mktmpdir('frontrun-cli') }
  let(:out) { StringIO.new }
  let(:err) { StringIO.new }

  after { FileUtils.rm_rf(root) }

  def cli(*argv)
    described_class.new(argv, out: out, err: err, env: {}, root: root).run
  end

  it 'prints usage without a command' do
    expect(cli).to eq(2)
    expect(err.string).to start_with('Usage: frontrun list')
  end

  it 'prints help' do
    expect(cli('--help')).to eq(0)
    expect(out.string).to include('frontrun status')
  end

  it 'prints the version' do
    expect(cli('-v')).to eq(0)
    expect(out.string).to eq("#{Frontrun::VERSION}\n")
  end

  it 'rejects an unknown command' do
    expect(cli('run')).to eq(2)
    expect(err.string).to eq("frontrun: unknown command run.\n")
  end

  it 'rejects invalid options' do
    expect(cli('list', '--only', 'everything')).to eq(2)
    expect(err.string).to eq("frontrun: invalid argument: --only everything.\n")
  end

  it 'rejects extra arguments' do
    expect(cli('status', 'now')).to eq(2)
    expect(cli('list', 'spec')).to eq(2)
    expect(err.string).to eq("frontrun: needless argument: now.\nfrontrun: needless argument: spec.\n")
  end

  it 'needs --only likely for --include-failed' do
    expect(cli('list', '--include-failed')).to eq(1)
    expect(err.string).to eq("frontrun: --include-failed needs --only likely.\n")
  end

  it 'needs a framework' do
    expect(cli('status')).to eq(1)
    expect(err.string).to eq("frontrun: cannot tell the test framework; set framework in .frontrun.yml.\n")
  end

  it 'reports configuration errors' do
    File.write(File.join(root, '.frontrun.yml'), "colour: blue\n")
    expect(cli('list')).to eq(1)
    expect(err.string).to eq("frontrun: .frontrun.yml has an unknown key colour.\n")
  end

  it 'lists test files without data' do
    FileUtils.mkdir_p(File.join(root, 'spec'))
    File.write(File.join(root, 'spec/a_spec.rb'), '')
    expect(cli('list', '--only', 'likely')).to eq(0)
    expect(out.string).to eq("spec/a_spec.rb\n")
    expect(err.string).to eq("frontrun: listing every test because there is no baseline yet.\n")
  end

  it 'describes missing data' do
    FileUtils.mkdir_p(File.join(root, 'test'))
    expect(cli('status')).to eq(0)
    expect(out.string).to eq(<<~TEXT)
      Data: tmp/frontrun.
      Framework: minitest.
      Baseline: none, because there is no baseline yet.
      History: 0 tests, 0 failed recently.
      Likely: every test, because there is no baseline yet.
    TEXT
  end

  {
    'rspec' => ['spec/subtract_spec.rb[1:1:1]', 'spec/subtract_spec.rb[1:1:2]', 'spec/add_spec.rb[1:1:1]'],
    'minitest' => ['test/subtract_test.rb:test_subtracts', 'test/subtract_test.rb:test_subtracts_below_zero',
                   'test/add_test.rb:test_adds']
  }.each do |framework, (failed, changed, other)|
    context "with #{framework}" do
      let(:project) { FixtureProject.new(framework) }
      let(:test_file) { failed.split(/[\[:]/).first }
      let(:framework) { framework }

      after { project.remove }

      def run_tests(env = {})
        framework == 'rspec' ? project.rspec(env: env) : project.minitest(env: env)
      end

      it 'lists every test before there is data' do
        result = project.frontrun('list', '--only', 'likely', '--format', 'tests')
        expect(result).to be_success
        expect(result.out.lines.map(&:chomp)).to include(failed, changed, other)
        expect(result.out.lines.size).to eq(4)
        expect(result.err).to include('frontrun: listing every test because there is no baseline yet.')
      end

      it 'lists likely tests after a change' do
        run_tests
        project.edit('lib/calculator.rb') { |source| source.sub('left - right', 'left - (right)') }
        result = project.frontrun('list', '--only', 'likely', '--format', 'tests', '--explain')
        expect(result.out.lines.map(&:chomp)).to contain_exactly(failed, changed)
        expect(result.err).to include("3  #{changed}  covers a changed line")
        files = project.frontrun('list', '--only', 'likely')
        expect(files.out).to eq("#{test_file}\n")
        status = project.frontrun('status')
        expect(status.out).to include("Framework: #{framework}.", 'Baseline: ', 'with Ruby', '4 tests.',
                                      'Changes: 1 file changed, 2 tests cover changed lines, 0 test files changed.',
                                      'Likely: tests in tiers 1 to 3.')
      end

      it 'includes recently failed tests on request' do
        run_tests
        run_tests('FAIL' => 'subtract')
        likely = project.frontrun('list', '--only', 'likely', '--format', 'tests')
        expect(likely.out).to eq('')
        result = project.frontrun('list', '--only', 'likely', '--include-failed', '--format', 'tests', '--explain')
        expect(result.out).to eq("#{failed}\n")
        expect(result.err).to include("4  #{failed}  failed recently")
        everything = project.frontrun('list', '--format', 'tests')
        expect(everything.out.lines.first).to eq("#{failed}\n")
        expect(everything.out.lines.size).to eq(4)
        expect(project.frontrun('status').out).to include('History: 4 tests, 1 failed recently.')
      end

      it 'lists every test when a change maps to no test' do
        run_tests
        project.write('lib/new.rb', "1\n")
        result = project.frontrun('list', '--only', 'likely')
        expect(result.out.lines.size).to eq(2)
        expect(result.err).to include('frontrun: listing every test because lib/new.rb is new.')
        expect(project.frontrun('status').out).to include('Likely: every test, because lib/new.rb is new.')
      end

      it 'reports a suite that fails to load' do
        project.write(test_file, 'raise "broken"')
        result = project.frontrun('list', '--format', 'tests')
        expect(result.status.exitstatus).to eq(1)
        expect(result.err).to include("frontrun: listing the #{framework} tests failed.")
      end
    end
  end
end
