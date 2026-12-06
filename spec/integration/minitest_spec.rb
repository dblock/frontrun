# frozen_string_literal: true

RSpec.describe 'Minitest integration' do
  let(:project) { FixtureProject.new('minitest') }

  after { project.remove }

  def run(*args, env: {})
    result = project.minitest('-v', *args, env: env)
    expect(result.out).to include('runs')
    result
  end

  def first_class(result)
    result.out[/^(AddTest|SubtractTest)#/, 1]
  end

  it 'records a baseline after a full passing run' do
    expect(run).to be_success
    expect(project.baseline).to include('sha' => project.head, 'framework' => 'minitest', 'tests' => 4)
    expect(project.coverage['AddTest#test_adds']).to eq(
      'file' => 'test/add_test.rb', 'lines' => { 'lib/calculator.rb' => [6], 'test/add_test.rb' => [7] }
    )
    expect(project.history.keys).to contain_exactly('AddTest#test_adds', 'AddTest#test_adds_negative_numbers',
                                                    'SubtractTest#test_subtracts', 'SubtractTest#test_subtracts_below_zero')
  end

  it 'runs recently failed tests first' do
    expect(run(env: { 'FAIL' => 'subtract' })).not_to be_success
    expect(File).not_to exist(project.path('tmp/frontrun/baseline.json'))
    # Later passing runs count too, so remember more than the last run.
    env = { 'FRONTRUN_FAILED_RUNS' => '5' }
    results = %w[1 2 3].map { |seed| run('--seed', seed, env: env) }
    expect(results.map { |result| first_class(result) }).to all(eq('SubtractTest'))
    expect(results.map { |result| result.out[/^SubtractTest#(\w+)/, 1] }).to all(eq('test_subtracts'))
  end

  it 'runs tests that cover changed lines first' do
    run
    project.edit('lib/calculator.rb') { |source| source.sub('left + right', 'left + (right)') }
    results = %w[1 2 3].map { |seed| run('--seed', seed) }
    expect(results.map { |result| first_class(result) }).to all(eq('AddTest'))
    expect(results.first.err).to include('frontrun: the working tree has changes, so no coverage is recorded.')
  end

  it 'records history but no baseline for part of the suite' do
    run('--name', '/test_adds/')
    expect(File).not_to exist(project.path('tmp/frontrun/baseline.json'))
    expect(project.history.keys).to contain_exactly('AddTest#test_adds', 'AddTest#test_adds_negative_numbers')
  end

  it 'records history but no baseline when not every test file loads' do
    project.minitest(files: ['test/add_test.rb'])
    expect(File).not_to exist(project.path('tmp/frontrun/baseline.json'))
    expect(project.history.size).to eq(2)
  end

  it 'writes nothing when turned off or under parallel_tests' do
    run(env: { 'FRONTRUN' => '0' })
    run(env: { 'TEST_ENV_NUMBER' => '2' })
    expect(File).not_to exist(project.path('tmp/frontrun'))
  end

  it 'records no coverage when tests run in parallel' do
    project.write('test/parallel_test.rb', "require 'test_helper'\nclass ParallelTest < Minitest::Test\n  parallelize_me!\n  def test_runs\n    assert(true)\n  end\nend\n")
    project.commit
    result = run
    expect(result.err).to include('frontrun: tests run in parallel, so no coverage is recorded.')
    expect(File).not_to exist(project.path('tmp/frontrun/baseline.json'))
    expect(project.history.size).to eq(5)
  end

  it "keeps Minitest's order on a configuration error" do
    project.write('.frontrun.yml', "colour: blue\n")
    result = run
    expect(result).to be_success
    expect(result.err).to include("frontrun: .frontrun.yml has an unknown key colour. Keeping Minitest's order.")
  end
end
