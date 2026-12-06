# frozen_string_literal: true

require 'open3'

module Frontrun
  # Runs the Git commands Frontrun needs, in the project root.
  class Git
    # Lines removed from the old file at old_start, and lines added in their place.
    Hunk = Struct.new(:old_start, :old_count, :removed, :added)
    # A file's change: :added, :deleted, :modified, or :binary.
    FileDiff = Struct.new(:path, :status, :hunks)

    def initialize(root)
      @root = root
    end

    def available?
      return @available if defined?(@available)

      out, ok = git('rev-parse', '--is-inside-work-tree')
      @available = ok && out.strip == 'true'
    end

    def head
      out, ok = git('rev-parse', 'HEAD')
      out.strip if ok
    end

    # Whether the working tree under the root has no changes, ignoring the given paths.
    def clean?(exclude: [])
      out, ok = git('status', '--porcelain', '--untracked-files=all', '--', '.', *exclude.map { |path| ":(exclude)#{path}" })
      ok && out.empty?
    end

    # Whether the commit exists locally, after fetching it from origin when it does not.
    def ensure_commit(sha)
      commit?(sha) || (git('fetch', '--quiet', '--depth=1', 'origin', sha)[1] && commit?(sha))
    end

    # The changes from a commit to the working tree, numbered by the lines of that commit.
    def diff(sha)
      out, ok = git('diff', '-U0', '--no-renames', '--no-color', '--no-ext-diff', '--relative',
                    '--src-prefix=a/', '--dst-prefix=b/', sha, '--')
      raise Error, "git diff #{sha} failed." unless ok

      Git.parse(out)
    end

    # Files Git does not track and does not ignore.
    def untracked
      out, ok = git('ls-files', '--others', '--exclude-standard', '-z')
      ok ? out.split("\0") : []
    end

    # Parses `git diff -U0` output.
    def self.parse(text)
      files = []
      in_hunk = false
      text.each_line(chomp: true) do |line|
        if (match = line.match(%r{\Adiff --git a/(.*) b/(.*)\z}))
          files << FileDiff.new(match[2], :modified, [])
          in_hunk = false
        elsif (match = line.match(/\A@@ -(\d+)(?:,(\d+))? \+\d+(?:,\d+)? @@/))
          files.last.hunks << Hunk.new(match[1].to_i, (match[2] || '1').to_i, [], [])
          in_hunk = true
        elsif in_hunk
          hunk = files.last.hunks.last
          hunk.removed << line[1..] if line.start_with?('-')
          hunk.added << line[1..] if line.start_with?('+')
        elsif files.any?
          status = header_status(line)
          files.last.status = status if status
        end
      end
      files
    end

    def self.header_status(line)
      if line.start_with?('new file mode') then :added
      elsif line.start_with?('deleted file mode') then :deleted
      elsif line.start_with?('Binary files ') then :binary
      end
    end

    private

    def commit?(sha)
      git('cat-file', '-e', "#{sha}^{commit}")[1]
    end

    def git(*)
      out, _err, status = Open3.capture3('git', '-c', 'core.quotepath=off', *, chdir: @root)
      [out, status.success?]
    rescue SystemCallError
      ['', false]
    end
  end
end
