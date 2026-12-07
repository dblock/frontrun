# frozen_string_literal: true

RSpec.describe 'RSpec integration' do
  let(:project) { FixtureProject.new('rspec') }

  after { project.remove }

  def run(*args, env: {})
    result = project.rspec('--format', 'documentation', *args, env: env)
    expect(result.out).to include('example')
    result
  end

  def first_group(result)
    result.out[/#(add|subtract)/, 1]
  end

  it 'records a baseline after a full passing run' do
    expect(run).to be_success
    expect(project.baseline).to include('sha' => project.head, 'framework' => 'rspec', 'tests' => 4)
    expect(project.coverage.keys).to contain_exactly(
      'spec/add_spec.rb Calculator#add adds', 'spec/add_spec.rb Calculator#add adds negative numbers',
      'spec/subtract_spec.rb Calculator#subtract subtracts', 'spec/subtract_spec.rb Calculator#subtract subtracts (2)'
    )
    expect(project.coverage['spec/add_spec.rb Calculator#add adds']).to eq(
      'file' => 'spec/add_spec.rb', 'lines' => { 'lib/calculator.rb' => [6], 'spec/add_spec.rb' => [6] }
    )
    expect(project.history.values.map { |entry| entry['passed'] }).to all(eq([true]))
  end

  it 'runs recently failed tests first' do
    result = run(env: { 'FAIL' => 'subtract' })
    expect(result).not_to be_success
    expect(File).not_to exist(project.path('tmp/frontrun/baseline.json'))
    expect(project.history['spec/subtract_spec.rb Calculator#subtract subtracts']['passed']).to eq([false])
    # Later passing runs count too, so remember more than the last run.
    env = { 'FRONTRUN_FAILED_RUNS' => '5' }
    %w[1 2 3].each { |seed| expect(first_group(run('--seed', seed, env: env))).to eq('subtract') }
  end

  it 'runs tests that cover changed lines first' do
    run
    baseline = project.baseline
    project.edit('lib/calculator.rb') { |source| source.sub('left - right', 'left - (right)') }
    results = %w[1 2 3].map { |seed| run('--seed', seed) }
    expect(results.map { |result| first_group(result) }).to all(eq('subtract'))
    expect(results.first.err).to include('frontrun: the working tree has changes, so no coverage is recorded.')
    expect(project.baseline).to eq(baseline)
  end

  it 'runs a changed test file first' do
    run
    project.write('spec/add_spec.rb', project.read('spec/add_spec.rb').sub('adds negative', 'adds two negative'))
    expect(%w[1 2 3].map { |seed| first_group(run('--seed', seed)) }).to all(eq('add'))
  end

  it 'records history but no baseline for part of the suite' do
    run('spec/add_spec.rb')
    expect(File).not_to exist(project.path('tmp/frontrun/baseline.json'))
    expect(project.history.keys).to contain_exactly('spec/add_spec.rb Calculator#add adds',
                                                    'spec/add_spec.rb Calculator#add adds negative numbers')
  end

  it 'forgets tests that no longer exist after a full run' do
    run
    File.delete(project.path('spec/add_spec.rb'))
    project.commit
    run
    expect(project.history.keys).to all(start_with('spec/subtract_spec.rb'))
    expect(project.baseline['tests']).to eq(2)
  end

  it 'records history but no baseline without recording' do
    run(env: { 'FRONTRUN_RECORD' => '0' })
    expect(project.history.size).to eq(4)
    expect(File).not_to exist(project.path('tmp/frontrun/baseline.json'))
  end

  it 'writes nothing when turned off or under parallel_tests' do
    run(env: { 'FRONTRUN' => '0' })
    run(env: { 'TEST_ENV_NUMBER' => '2' })
    expect(File).not_to exist(project.path('tmp/frontrun'))
  end

  it 'writes nothing on a dry run' do
    run('--dry-run')
    expect(File).not_to exist(project.path('tmp/frontrun'))
  end

  it 'keeps the order RSpec chose on a configuration error' do
    project.write('config/frontrun.yml', "colour: blue\n")
    result = run
    expect(result).to be_success
    expect(result.err).to include("frontrun: config/frontrun.yml has an unknown key colour. Keeping RSpec's order.")
  end

  describe 'FRONTRUN_ONLY' do
    def names(result)
      result.out.lines.grep(/\A    \S/).map(&:strip)
    end

    it 'runs only the examples that cover changed lines' do
      run
      project.edit('lib/calculator.rb') { |source| source.sub('left + right', 'left + (right)') }
      result = run(env: { 'FRONTRUN_ONLY' => 'affected' })
      expect(result).to be_success
      expect(names(result)).to contain_exactly('adds', 'adds negative numbers')
      expect(result.err).to include('frontrun: running 2 of 4 tests: 2 cover changed lines.')
      expect(result.err).not_to include('working tree')
    end

    it 'adds recently failed examples when likely, and writes no baseline' do
      run
      run(env: { 'FAIL' => 'subtract' })
      baseline = File.read(project.path('tmp/frontrun/baseline.json'))
      result = run(env: { 'FRONTRUN_ONLY' => 'likely' })
      expect(names(result)).to eq(['subtracts'])
      expect(result.err).to include('frontrun: running 1 of 4 tests: 1 failed recently.')
      expect(File.read(project.path('tmp/frontrun/baseline.json'))).to eq(baseline)
      expect(project.history.values.map { |entry| entry['passed'].last }).to all(be(true))
    end

    it 'stops at the first failure with --fail-fast' do
      run
      project.edit('lib/calculator.rb') { |source| source.sub('left + right', 'left - right') }
      result = run('--fail-fast', env: { 'FRONTRUN_ONLY' => 'affected' })
      expect(result).not_to be_success
      expect(result.out).to include('1 example, 1 failure')
    end

    it 'runs nothing when no test covers the changes' do
      run
      result = run(env: { 'FRONTRUN_ONLY' => 'affected' })
      expect(result).to be_success
      expect(result.out).to include('0 examples, 0 failures')
      expect(result.err).to include('frontrun: no tests cover the changes.')
    end

    it 'runs every example and records a baseline without data' do
      result = run(env: { 'FRONTRUN_ONLY' => 'affected' })
      expect(result.out).to include('4 examples, 0 failures')
      expect(result.err).to include('frontrun: running every test because there is no baseline yet.')
      expect(project.baseline).to include('tests' => 4)
    end

    it 'runs every example when a change maps to no test' do
      run
      project.write('lib/new.rb', "1\n")
      result = run(env: { 'FRONTRUN_ONLY' => 'affected' })
      expect(result.out).to include('4 examples, 0 failures')
      expect(result.err).to include('frontrun: running every test because lib/new.rb is new.')
    end

    it 'runs every example for an unknown value' do
      result = run(env: { 'FRONTRUN_ONLY' => 'some' })
      expect(result.out).to include('4 examples, 0 failures')
      expect(result.err).to include('frontrun: FRONTRUN_ONLY must be likely or affected, not "some".')
    end
  end
end
