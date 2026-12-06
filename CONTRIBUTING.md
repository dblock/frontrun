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

CI runs separate Test, Lint, and Package workflows. Tests run on Ruby 3.3 with Minitest 5 and 6, and Ruby 4.0 with Minitest 6, listed as one `matrix.entry` array. Set `MINITEST_VERSION`, for example `MINITEST_VERSION="~> 5.0" bundle update minitest`, to test another Minitest locally. Pin every action to a full commit SHA with a version comment.

## Tests

Specs live in `spec/`, with the core in `spec/frontrun/` and framework runs in `spec/integration/`. Test the core directly, and test the adapters and command line by running real fixture projects from `spec/fixtures/` with RSpec, Minitest, and `frontrun` in subprocesses. `spec/support/fixture_project.rb` copies a fixture into its own Git repository, and `spec/support/subprocess_coverage.rb` adds subprocess coverage to the report through `RUBYOPT`. `spec/integration/demos_spec.rb` runs the steps of the demos in `demos/` the same way; update it and the demo READMEs together, and record the demos again with `vhs demo.tape` when their output changes. Use `example.com` for any email address in fixtures.

## Pull Requests

- Work on a `dblock/<topic>` branch from `master`, or from the PR below it in a stack. Use a separate worktree only for work that runs in parallel with other work in this repository.
- Stack dependent changes as separate PRs, each targeting the branch below it, and register the stack with `gh stack link`.
- Keep one coherent commit per PR. Amend it and push with `git push --force-with-lease=refs/heads/<branch>:<sha>` after fetching.
- Only rebase merges are allowed. `master` blocks force pushes and deletion, and requires PRs.
- Update affected documentation.
- Add user-visible changes to the Next section of `CHANGELOG.md`, oldest first, as `- [#123](https://github.com/dblock/frontrun/pull/123): Description - [@author](https://github.com/author).`, above `- Your contribution here.`, which stays last.
- After a PR merges, confirm it on GitHub, then delete the local branch and any clean worktree.

See [RELEASING.md](RELEASING.md) for releases.
