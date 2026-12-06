<img src="assets/logo.svg" alt="A red chevron ahead of a green chevron on a dark green square: failing tests run first." width="107">

# Frontrun

[![Test](https://github.com/dblock/frontrun/actions/workflows/test.yml/badge.svg)](https://github.com/dblock/frontrun/actions/workflows/test.yml) [![Lint](https://github.com/dblock/frontrun/actions/workflows/lint.yml/badge.svg)](https://github.com/dblock/frontrun/actions/workflows/lint.yml) [![Package](https://github.com/dblock/frontrun/actions/workflows/package.yml/badge.svg)](https://github.com/dblock/frontrun/actions/workflows/package.yml) [![Coverage Status](https://coveralls.io/repos/github/dblock/frontrun/badge.svg?branch=master)](https://coveralls.io/github/dblock/frontrun?branch=master)

Run the tests most likely to fail first, based on the code you changed and the tests that failed last time. Frontrun plugs into RSpec and Minitest, and lists the likely tests for other runners.

To watch it reorder a suite, follow the [RSpec](demos/rspec/README.md) or [Minitest](demos/minitest/README.md) demo.

## Installation

Frontrun requires Ruby 3.3 or newer, and Git. It has not been published yet.

```ruby
group :test do
  gem 'frontrun', github: 'dblock/frontrun'
end
```

## Usage

Require Frontrun after SimpleCov, if you use it, and before the code under test.

For RSpec, in `spec/spec_helper.rb`:

```ruby
require 'frontrun/rspec'
```

For Minitest, in `test/test_helper.rb`:

```ruby
require 'minitest/autorun'
require 'frontrun/minitest'
```

Run your tests as usual. Each full passing run on a clean working tree records which lines each test runs into `tmp/frontrun/`. Every run records which tests failed. The next run puts tests in five tiers and runs them in this order:

1. Tests that cover a changed line and failed recently.
2. Tests in a new or changed test file.
3. Tests that cover a changed line.
4. Tests that failed recently.
5. Everything else.

Changes are everything since the last full passing run: later commits, uncommitted edits, and new files. Within a tier, shorter tests run first, and the random seed breaks ties. Without data, the order is the framework's own.

Keep `tmp/frontrun/` between CI runs, for example with [actions/cache](https://github.com/actions/cache), so that each build starts from the last passing one.

```yaml
- uses: actions/cache@v6
  with:
    path: tmp/frontrun
    key: frontrun-${{ github.sha }}
    restore-keys: frontrun-
```

To run only some tests, set `FRONTRUN_ONLY`. `likely` runs tiers 1 to 4, and `affected` runs tiers 1 to 3, leaving out tests that only failed recently. They still run in tier order, so `--fail-fast` stops at the first likely failure.

```console
$ FRONTRUN_ONLY=likely bundle exec rspec
frontrun: running 2 of 10 tests: 2 cover changed lines.
```

When no test covers the changes, no test runs. When Frontrun cannot connect a change to tests, such as a new file or a change to `Gemfile.lock`, or there is no data yet, every test runs and Frontrun says why. A selected run records failures but never coverage.

To list tests for another runner, run `frontrun list`. It prints test files in order, or single tests with `--format tests`. `--only likely` and `--only affected` pick tests as `FRONTRUN_ONLY` does. `--explain` prints each test's tier and reason to standard error.

```console
$ bundle exec frontrun list --only likely --format tests --explain
spec/calculator_spec.rb[1:2:1]
3  spec/calculator_spec.rb[1:2:1]  covers a changed line
```

`frontrun status` describes the data and the changes.

## Configuration

Settings go in `.frontrun.yml`, or a file that `FRONTRUN_CONFIG` names.

```yaml
dir: tmp/frontrun          # where the data lives
record: true               # record coverage on full passing runs
failed_runs: 1             # a test failed recently if it failed in this many last runs
ignore: ['**/*.md', 'docs/**/*']
full_run: ['Gemfile', 'Gemfile.lock', '*.gemspec', '.frontrun.yml', '.rspec']
framework: rspec           # rspec or minitest, detected from spec/ or test/
test_files: ['spec/**/*_spec.rb']
```

Changes to `ignore` paths are ignored, and changes to `full_run` paths make `FRONTRUN_ONLY` and `--only` pick every test.

| Variable               | Effect                                  |
| ---                    | ---                                     |
| `FRONTRUN=0`           | Turns Frontrun off.                     |
| `FRONTRUN_RECORD=0`    | Records failures but not coverage.      |
| `FRONTRUN_DIR`         | Overrides `dir`.                        |
| `FRONTRUN_FAILED_RUNS` | Overrides `failed_runs`.                |
| `FRONTRUN_CONFIG`      | Names the configuration file.           |
| `FRONTRUN_ONLY`        | Runs only `likely` or `affected` tests. |

Under [parallel_tests](https://github.com/grosser/parallel_tests), detected by `TEST_ENV_NUMBER` or `PARALLEL_TEST_GROUPS`, each process orders its own tests and writes nothing. With `FRONTRUN_ONLY`, each process runs the selected tests among its own.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md), [DESIGN.md](DESIGN.md), [RELEASING.md](RELEASING.md), [SECURITY.md](SECURITY.md), and [CHANGELOG.md](CHANGELOG.md).

## License

MIT License, see [LICENSE.txt](LICENSE.txt).
