# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'tmpdir'

# A throwaway Git repository for specs of the core classes.
module GitRepo
  def self.included(base)
    base.let(:root) { File.realpath(Dir.mktmpdir('frontrun-repo')) }
    base.after { FileUtils.rm_rf(root) }
  end

  def git(*args)
    out, err, status = Open3.capture3('git', *args, chdir: root)
    raise "git #{args.join(' ')} failed: #{err}" unless status.success?

    out
  end

  def init_repo(files = {})
    git('init', '--quiet', '--initial-branch=master')
    files.each { |file, content| write(file, content) }
    commit
  end

  def write(file, content)
    path = File.join(root, file)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
  end

  def commit
    git('add', '--all')
    git('-c', 'user.name=Frontrun', '-c', 'user.email=frontrun@example.com', 'commit', '--quiet', '--allow-empty', '-m', 'Change.')
    git('rev-parse', 'HEAD').strip
  end
end
