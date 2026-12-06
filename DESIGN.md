# Design

Frontrun orders a test run so that the tests most likely to fail run first, and lists those tests for other runners. It plugs into a normal RSpec or Minitest run and never runs tests itself. The [README](README.md) and [docs/](docs/) describe its options and limitations for users.

## Goals and Non-Goals

Frontrun does three things:

- Records which lines each test runs, which tests failed, and how long each took.
- Orders the next run by that data and the changes since the last full passing run.
- Lists tests in that order, or only the likely ones, for other runners such as [parallel_tests](https://github.com/grosser/parallel_tests) and [bored-ci](https://github.com/dblock/bored-ci).

These are out of scope for the first version:

- Merging data from parallel or sharded runs.
- Remote data stores.
- Weighted scores, learned predictions, or pluggable rankers.
- Frameworks other than RSpec and Minitest.
- Branch or method coverage.
- Watch mode, or a runner that wraps the test command.

## Alternatives

Several gems select tests from a coverage map, such as [gitlab-crystalball](https://gitlab.com/gitlab-org/ruby/gems/crystalball), [rails_tia](https://github.com/willnet/rails_tia), and [spectracer](https://github.com/mitchbne/spectracer). They choose which tests to run but do not order them. [Kaisoku](https://github.com/ydah/kaisoku) runs previous failures first, but it replaces the test command and maps whole files. Frontrun orders tests inside the project's own test command, matches changed lines, and keeps SimpleCov working.

## Data

Frontrun keeps its data in one directory, `tmp/frontrun/` by default, which CI caches between runs.

- `baseline.json` holds the commit the coverage map was recorded at, when, the Ruby version, and the data format version.
- `coverage.json.gz` maps each test to the lines it ran in each file.
- `history.json` holds each test's results in its last runs and its duration.

A full passing run on a clean working tree writes the coverage map and the baseline, and only if `HEAD` did not move during the run. A filtered run, a failing run, a run with uncommitted changes, or a run under parallel_tests never replaces them, since its lines would not match the baseline commit. Every run that is not under parallel_tests updates the history.

A map from another Ruby minor version or data format is not used, since line counts differ between Ruby versions.

## Recording

Frontrun reads Ruby's `Coverage` counters with `Coverage.peek_result` after each test and subtracts the previous snapshot. The lines whose counts went up belong to that test. It starts `Coverage` in lines mode when nothing else has, and never clears or stops the counters, so SimpleCov's totals stay correct.

- Frontrun must load before the code under test. Code loaded earlier is not measured.
- SimpleCov must load before Frontrun, since `Coverage` can be set up only once.
- If coverage runs in a mode without line counts, such as `oneshot_lines`, Frontrun warns and does not record.

Recording is on by default for full runs and can be turned off in configuration or with `FRONTRUN_RECORD=0`.

In a large suite, recording costs the most, because each test reads the counters of every loaded file. The recorder caches each file's path relative to the root, or that the file is outside the project, because every snapshot sees the same files. This saves two string allocations per project file per test, and cuts a 5,000-test recording run by about 16%. Two other options were rejected:

- Comparing counts in the same pass that reads them, instead of building a snapshot first, gained nothing over the cache.
- Caching by path object identity would avoid hashing paths, but relies on `Coverage.peek_result` returning the same strings on every call, which is not documented.

## Changes

Frontrun diffs the baseline commit against the working tree, including uncommitted and untracked files. Changes are therefore everything since the last full passing run: commits made since, on any branch, staged and other edits, deleted files, and new files. Changed lines come out of `git diff` in the baseline's line numbers, which are the coordinates of the coverage map, so later edits that move lines do not matter.

When the baseline commit is missing from a shallow clone, Frontrun fetches it with `git fetch --depth=1 origin <sha>`. If that fails, it uses the default order.

The rules are conservative, so that `--only` and `FRONTRUN_ONLY` never skip a test that could fail:

- Hunks of only blank lines and comments are ignored.
- A pure insertion maps to the lines on both sides of it.
- A changed line that no test ran, a new non-test file, a non-Ruby file, and a `full_run` path mean every test is likely.
- Renames count as a deleted file and a new file.

A local baseline is only as fresh as the last full passing run on a clean tree, which developers rarely do. The older it is, the more changes fall outside the map and the more often every test is likely. Copying `tmp/frontrun` from CI to a laptop gives it the default branch's last passing build as its baseline. Rename detection and merging coverage from partial runs are possible later improvements.

## Order

Every test falls in one tier:

1. Covers a changed line and failed recently.
2. Lives in a new or changed test file.
3. Covers a changed line.
4. Failed recently.
5. Everything else.

A test failed recently when it failed in any of its last N recorded runs, where N is 1 by default. Within a tier, shorter tests run first, and the run's random seed breaks ties so that order dependencies still surface.

RSpec runs each example group, and Minitest each test class, as a unit. Frontrun orders groups and classes by the best tier of any test in them, and tests within them by their own tier.

Minitest::Spec numbers anonymous `it` blocks, so adding an example renumbers the ones after it and resets their history.

## Test Identity

Data is keyed by names that survive edits elsewhere in a file.

- An RSpec example is its file and full description, with a counter for duplicates.
- A Minitest test is `Class#method`.

Renaming a test resets its history. Its file changed, so it still runs early.

## Listing

`frontrun list` prints the tests in tier order, as files or as single tests in the runner's own format: `spec/user_spec.rb[1:2:1]` for RSpec and `test/user_test.rb:test_name` for Minitest. RSpec IDs come from loading the suite without running it.

`--only likely` prints tests that cover a changed line, are in a changed test file, or failed recently: tiers 1 to 4. `--only affected` leaves out tests that only failed recently: tiers 1 to 3. When a changed file is not in the coverage map, or there is no usable baseline, both print every test and say why. Configuration lists paths to ignore, such as documentation, and paths that always mean a full run, such as `Gemfile.lock`.

## Selected Runs

`FRONTRUN_ONLY` picks tests by the same rules as `--only`, inside the test run itself. It is an environment variable only, so that no committed file can make every run partial. When nothing is affected, no test runs, because the coverage map shows that no test reaches the changes. The selected tests keep their tier order, so `--fail-fast` still stops at the first likely failure.

The RSpec adapter gives each example derived metadata with its ID and excludes the rest with `filter_run_excluding`, so RSpec reports the filter as usual. RSpec applies filters after every spec file loads, so the selection sees the whole suite. The Minitest adapter drops the rest from `runnable_methods`. A selected run is never complete, so it records failures but no baseline.

## Parallel Runs

Under parallel_tests, detected by `TEST_ENV_NUMBER`, each process orders its own tests but writes no data, since no process sees the whole suite. With `--group-by found` and `--fail-fast`, an ordered `frontrun list` spreads the likely files across processes and stops at the first failure.

## Adapters

A framework-neutral core holds configuration, the data store, the diff, recording, and ranking. Each framework adapter lists tests with their identities, wraps each test for recording, applies the order, and reports results. The adapters integrate as follows:

- The RSpec adapter replaces the global ordering in `config.ordering_registry`, and only when it is RSpec's random or defined order. `register_ordering(:global)` cannot be used, because `--order random` in `.rspec` is a forced option that ignores it. Frontrun installs its ordering again as each group is defined, so a later `config.order = :random` does not undo it. Without data it delegates to the ordering it replaced. Results come from a reporter listener, and coverage from an `around` hook.
- The Minitest adapter is a Minitest plugin. It sorts the classes after Minitest shuffles `Minitest::Runnable.runnables`, and sorts each random-order class's `runnable_methods`. A class that runs in parallel turns coverage off for the run, since coverage cannot tell parallel tests apart.
- `frontrun list --format tests` loads the suite in a subprocess with `FRONTRUN=0`, without running it.

## Benchmarks

The benchmarks use [`benchmark-ips`](https://github.com/evanphx/benchmark-ips), which warms up, repeats each block for a set time, and reports the spread, so timings are not hand-rolled. They generate their projects from a fixed seed instead of committing large fixtures, so sizes are easy to change and every run sees the same suite.

Whole runs go through subprocesses, as users run them, so they include loading Ruby, the framework, and Frontrun. The phases run in process against the RSpec project only, because the core does not depend on the framework. Each benchmark checks its results first, so a broken change cannot look fast. CI posts the quick profile's table without thresholds, because shared runners vary too much for a timing to fail a build.

## Logo

The logo in `assets/logo.svg` is a hand-written SVG: two chevrons on a dark green square, like a fast-forward button. The red chevron comes first, for the failing tests that run first, and the green one follows, for the tests that pass. The chevrons use the xterm terminal red `#cd0000` and green `#00cd00` that RSpec and Minitest print, on `#0f5132`. Two chevrons with a gap stay legible down to 16px, where three blur together. Edit the SVG directly; no render step is needed. The logo uses this repository's [MIT license](LICENSE.txt).
