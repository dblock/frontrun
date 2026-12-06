# frozen_string_literal: true

RSpec.describe 'RSpec integration' do
  let(:project) { FixtureProject.new('rspec') }

  after { project.remove }

  def run(*args, env: {})
    result = project.rspec('--format', 'documentation', *args, env: env)
    expect(result.out).to include('examples')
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
    project.write('.frontrun.yml', "colour: blue\n")
    result = run
    expect(result).to be_success
    expect(result.err).to include("frontrun: .frontrun.yml has an unknown key colour. Keeping RSpec's order.")
  end
end
