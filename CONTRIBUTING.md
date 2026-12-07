# Contributing

Make one focused change per pull request, and read [DESIGN.md](DESIGN.md) first.

## Setup and Validation

Ruby 3.3 or newer is supported.

```sh
bundle install
bundle exec rake
bundle exec rake build
```

- `bundle exec rake` runs the specs and RuboCop. Run it before every push.
- `bundle exec rake build` builds the gem into `pkg/`. Run it when packaging changes.
- Coverage reports (HTML and LCOV) go to `coverage/`, and CI sends them to Coveralls. Check line and branch coverage of `lib/` for every change.

RuboCop also checks documentation and YAML:

- `rubocop-prose` checks Markdown prose, including title-case headings.
- `rubocop-md` checks Ruby code blocks in Markdown.
- `rubocop-spellcheck` checks spelling in comments and documentation, not Ruby strings.
- `rubocop-yaml` checks YAML.

Keep each paragraph on one source line. Fix spelling mistakes, and add only reviewed project words to `.spellcheck.txt`. Use title case for workflow, job, and step names.

Danger checks the changelog in PR CI, and you do not run it locally. It runs through the reusable [danger-pr-comment](https://github.com/danger/danger-pr-comment) workflows: a read-only job runs `danger dry_run`, and a separate `workflow_run` job posts the report without running contributed code. It posts nothing when there are no findings.

CI runs separate Test, Lint, Package, and Benchmarks workflows.

- Tests run on Ruby 3.3 with Minitest 5 and 6, and Ruby 4.0 with Minitest 6, listed as one `matrix.entry` array.
- To test another Minitest locally, set `MINITEST_VERSION`, for example `MINITEST_VERSION="~> 5.0" bundle update minitest`.
- Pin every action to a full commit SHA with a version comment.
- Most of the Test job is the specs' real subprocess runs, and each costs a Ruby start with `bundler/setup` and SimpleCov. Gems are cached, and each workflow cancels superseded PR runs.

## Tests

Specs live in `spec/`, with the core in `spec/frontrun/` and framework runs in `spec/integration/`.

- Test the core directly, and test the adapters and command line by running real fixture projects from `spec/fixtures/` with RSpec, Minitest, and `frontrun` in subprocesses.
- `spec/support/fixture_project.rb` copies a fixture into its own Git repository, and `spec/support/subprocess_coverage.rb` adds subprocess coverage to the report through `RUBYOPT`.
- `spec/integration/demos_spec.rb` runs the steps of the demos in `demos/` the same way. Update it and the demo READMEs together, and record the demos again with `vhs demo.tape` when their output changes. Commit the tape first, because a dirty working tree records no coverage. Then run `bundle exec rake demos` once to shrink the new recordings, which needs `ffmpeg` and `gifsicle`.
- Use `example.com` for any email address in fixtures.

## Benchmarks

`bench/` times Frontrun on generated projects with [`benchmark-ips`](https://github.com/evanphx/benchmark-ips).

```sh
bundle exec rake bench
BENCH_PROFILE=quick bundle exec rake bench
```

- `bench/project.rb` generates a project in a temporary Git repository from a fixed seed, with RSpec or Minitest tests that call methods spread across library files. It then edits a few of those methods.
- `bench/bench.rb` times whole runs in subprocesses: without Frontrun, recording a baseline, ordering by the changes, and with `FRONTRUN_ONLY=affected`. For RSpec it also times each phase in process: reading the data, indexing the coverage map, loading the plan with `git diff`, ranking, recording one test, and writing the baseline.
- Before timing, it checks the results: the baseline has every test, the plan finds exactly the tests that call the edited methods, a selected run runs only those, and recording finds the changed line. A failed check stops the run.
- The full profile runs 100, 1,000, and 5,000 tests. The quick profile runs 100 and 1,000 for less time, and the Benchmarks workflow runs it and posts the table to the job summary. It sets no thresholds, because runners vary.

To compare a change, run the same profile on the base branch and on the change, on the same idle machine, and compare the tables.

## Pull Requests

- Work on a `dblock/<topic>` branch from `master`, or from the PR below it in a stack. Use a separate worktree only for work that runs in parallel with other work in this repository.
- Stack dependent changes as separate PRs, each targeting the branch below it, and register the stack with `gh stack link`.
- Keep one coherent commit per PR. Amend it and push with `git push --force-with-lease=refs/heads/<branch>:<sha>` after fetching.
- Only rebase merges are allowed. `master` blocks force pushes and deletion, and requires PRs.
- Update affected documentation.
- Add user-visible changes to the Next section of `CHANGELOG.md`, oldest first, as `- [#123](https://github.com/dblock/frontrun-rb/pull/123): Description - [@author](https://github.com/author).`, above `- Your contribution here.`, which stays last.
- After a PR merges, confirm it on GitHub, then delete the local branch and any clean worktree.

See [RELEASING.md](RELEASING.md) for releases.
