# frozen_string_literal: true

RSpec.describe Frontrun::Git do
  include GitRepo

  subject(:repo) { described_class.new(root) }

  describe '.parse' do
    it 'parses files, statuses, and hunks' do
      diffs = described_class.parse(<<~DIFF)
        diff --git a/lib/a.rb b/lib/a.rb
        index 1..2 100644
        --- a/lib/a.rb
        +++ b/lib/a.rb
        @@ -3 +3 @@ class A
        -  old
        +  new
        @@ -10,0 +11,2 @@
        +  one
        +  two
        diff --git a/lib/b.rb b/lib/b.rb
        new file mode 100644
        diff --git a/lib/c.rb b/lib/c.rb
        deleted file mode 100644
        diff --git a/logo.png b/logo.png
        Binary files a/logo.png and b/logo.png differ
      DIFF
      expect(diffs.map { |diff| [diff.path, diff.status] }).to eq(
        [['lib/a.rb', :modified], ['lib/b.rb', :added], ['lib/c.rb', :deleted], ['logo.png', :binary]]
      )
      expect(diffs.first.hunks.map(&:to_a)).to eq([[3, 1, ['  old'], ['  new']], [10, 0, [], ['  one', '  two']]])
    end

    it 'parses nothing' do
      expect(described_class.parse('')).to eq([])
    end
  end

  it 'is not available outside a repository' do
    expect(repo).not_to be_available
    expect(repo.head).to be_nil
    expect(repo.untracked).to eq([])
    expect { repo.diff('HEAD') }.to raise_error(Frontrun::Error, 'git diff HEAD failed.')
  end

  it 'is not available in a missing directory' do
    expect(described_class.new(File.join(root, 'missing'))).not_to be_available
  end

  it 'reads a repository' do
    sha = init_repo('lib/a.rb' => "one\ntwo\n", 'tmp/frontrun/history.json' => '{}')
    expect(repo).to be_available
    expect(repo.head).to eq(sha)
    expect(repo).to be_clean
    expect(repo.ensure_commit(sha)).to be(true)
    write('lib/a.rb', "one\n2\n")
    write('lib/ünïcode.rb', "new\n")
    write('tmp/frontrun/baseline.json', '{}')
    expect(repo).not_to be_clean
    write('lib/a.rb', "one\ntwo\n")
    File.delete(File.join(root, 'lib/ünïcode.rb'))
    expect(repo.clean?(exclude: ['tmp/frontrun'])).to be(true)
    write('lib/a.rb', "one\n2\n")
    write('lib/ünïcode.rb', "new\n")
    expect(repo.diff(sha).map(&:path)).to eq(['lib/a.rb'])
    expect(repo.untracked).to contain_exactly('lib/ünïcode.rb', 'tmp/frontrun/baseline.json')
  end

  it 'reports a missing commit when there is no remote' do
    init_repo
    expect(repo.ensure_commit('0' * 40)).to be(false)
  end

  it 'fetches a missing commit from origin' do
    first = init_repo('a.rb' => "a\n")
    write('a.rb', "b\n")
    sha = commit
    git('config', 'uploadpack.allowAnySHA1InWant', 'true')
    clone = File.join(root, 'clone')
    system('git', 'clone', '--quiet', '--depth=1', "file://#{root}", clone, exception: true)
    cloned = described_class.new(clone)
    expect(cloned.ensure_commit(sha)).to be(true)
    expect(cloned.ensure_commit(first)).to be(true)
  end
end
