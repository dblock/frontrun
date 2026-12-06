# GitHub Actions

## Keeping Data Between Builds

Frontrun keeps its data in `tmp/frontrun/`. Restore it before the tests and save it after them, even when they fail, because those failures run first next time. The plain `actions/cache` action saves only when the job passes, so use its separate restore and save actions.

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: ruby/setup-ruby@v1
    with:
      bundler-cache: true
  - uses: actions/cache/restore@v6
    with:
      path: tmp/frontrun
      key: frontrun-${{ github.run_id }}-${{ github.run_attempt }}
      restore-keys: frontrun-
  - run: bundle exec rspec
  - uses: actions/cache/save@v6
    if: always()
    with:
      path: tmp/frontrun
      key: frontrun-${{ github.run_id }}-${{ github.run_attempt }}
```

- Each run saves under its own key, because a cache entry cannot be overwritten. The restore step picks the newest entry that starts with `frontrun-`.
- A pull request can restore entries saved on its base branch, so it starts from the last build there.
- A shallow checkout is enough, because Frontrun fetches the commit of the last recorded run when it needs it.
- In a matrix, add the matrix values to both keys, so that each entry keeps its own data.

## Strategies

Each strategy below replaces the `run` step above. Coverage is recorded only by a run of every test that passes, so every strategy needs some builds that run everything.

### Likely Tests First, Then Everything

This is the strategy in the README, and a good default.

```yaml
- run: bundle exec rspec --fail-fast
  env:
    FRONTRUN_ONLY: likely
- run: bundle exec rspec
```

The first step runs only the likely tests and stops at the first failure, which fails the job. When they pass, the second step runs everything and records coverage. The likely tests run twice in a passing build, which is the price of a quick signal with a full check behind it.

### Run Everything, Likely Failures First

```yaml
- run: bundle exec rspec
```

Every build runs every test, and the likely failures come first in the log. Each passing build records coverage. Use this when you want every failure from every build.

### Stop at the First Failure

```yaml
- run: bundle exec rspec --fail-fast
```

A broken build fails as soon as the first likely failure runs, often in seconds. A passing build still runs every test and records coverage. A failing build records the failure but not coverage. Minitest has no built-in option to stop at the first failure.

### Only Likely Tests on Pull Requests

```yaml
- run: bundle exec rspec
  env:
    FRONTRUN_ONLY: ${{ github.event_name == 'pull_request' && 'likely' || '' }}
```

Pull requests run only the likely tests, and builds of the default branch run everything and record the coverage that pull requests restore. An empty `FRONTRUN_ONLY` counts as unset. A selected run can miss a failure that coverage cannot see, such as one in code loaded before Frontrun, so the build after a merge catches what a pull request missed.

### Parallel Runs

Under [parallel_tests](https://github.com/grosser/parallel_tests), each process orders its own tests, and with `FRONTRUN_ONLY` runs the selected tests among its own. Parallel processes write nothing, so record data in a build that runs the tests in one process, such as builds of the default branch. See [Limitations](limitations.md).
