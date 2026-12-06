# frozen_string_literal: true

RSpec.describe Frontrun::Changes do
  include GitRepo

  let(:config) { Frontrun::Configuration.new(root: root) }
  let(:store) { Frontrun::Store.new(config.data_path) }
  let(:source) { "class A\n  def a\n    1\n  end\n\n  def b\n    2\n  end\nend\n" }
  let(:coverage) do
    {
      'A a' => { 'file' => 'spec/a_spec.rb', 'lines' => { 'lib/a.rb' => [3] } },
      'A b' => { 'file' => 'spec/a_spec.rb', 'lines' => { 'lib/a.rb' => [7] } },
      'A load' => { 'file' => 'spec/a_spec.rb', 'lines' => { 'lib/a.rb' => [1, 2, 6] } }
    }
  end

  def changes
    described_class.new(config: config, store: store, git: Frontrun::Git.new(root), framework: 'rspec')
  end

  def record
    sha = init_repo('lib/a.rb' => source, 'spec/a_spec.rb' => "# spec\n", 'README.md' => "# A\n", 'Gemfile' => '')
    store.write_baseline(sha: sha, framework: 'rspec', tests: coverage)
  end

  it 'needs a baseline' do
    expect(changes.problem).to eq('there is no baseline yet')
    expect(changes.full_reason).to eq('there is no baseline yet')
  end

  it 'needs Git' do
    store.write_baseline(sha: 'abc', framework: 'rspec', tests: coverage)
    expect(changes.problem).to eq('Git is not available')
  end

  it 'needs the baseline commit' do
    init_repo
    store.write_baseline(sha: 'f' * 40, framework: 'rspec', tests: coverage)
    expect(changes.problem).to eq('the baseline commit ffffffffffff is not available')
  end

  it 'finds nothing without changes' do
    record
    expect(changes).to have_attributes(problem: nil, full_reason: nil, affected: be_empty, unmapped: {}, paths: [])
  end

  it 'maps changed lines to the tests that ran them' do
    record
    write('lib/a.rb', source.sub('    2', '    3'))
    expect(changes.affected).to contain_exactly('A b')
    expect(changes.full_reason).to be_nil
  end

  it 'maps a pure insertion to the lines around it' do
    record
    write('lib/a.rb', source.sub("    1\n", "    1\n    0\n"))
    expect(changes.affected).to contain_exactly('A a')
  end

  it 'maps a removal' do
    record
    write('lib/a.rb', source.sub("    2\n", ''))
    expect(changes.affected).to contain_exactly('A b')
  end

  it 'ignores blank and comment changes' do
    record
    write('lib/a.rb', source.sub("\n\n", "\n\n  # Explains b.\n\n"))
    expect(changes).to have_attributes(affected: be_empty, unmapped: {}, paths: ['lib/a.rb'])
  end

  it 'reports a change that no test runs' do
    record
    write('lib/a.rb', "#{source}A.new\n")
    expect(changes.full_reason).to eq('lib/a.rb changes line 9, which no test runs')
  end

  it 'reports new, non-Ruby, and full-run files' do
    record
    write('lib/new.rb', "1\n")
    write('config/app.yml', "a: 1\n")
    write('Gemfile', "source 'https://rubygems.org'\n")
    expect(changes.unmapped).to eq(
      'config/app.yml' => 'is new', 'Gemfile' => 'always means a full run', 'lib/new.rb' => 'is new'
    )
    commit
    expect(changes.unmapped).to eq(
      'Gemfile' => 'always means a full run', 'config/app.yml' => 'is not a Ruby file', 'lib/new.rb' => 'is new'
    )
  end

  it 'collects changed and new test files, and ignores ignored files' do
    record
    write('spec/a_spec.rb', "# spec 2\n")
    write('spec/b_spec.rb', "# spec\n")
    write('README.md', "# B\n")
    expect(changes).to have_attributes(test_files: Set['spec/a_spec.rb', 'spec/b_spec.rb'], unmapped: {})
    expect(changes.paths).to contain_exactly('spec/a_spec.rb', 'spec/b_spec.rb')
  end

  it 'maps a deleted file through its old lines' do
    record
    File.delete(File.join(root, 'lib/a.rb'))
    expect(changes.affected).to contain_exactly('A a', 'A b', 'A load')
  end
end
