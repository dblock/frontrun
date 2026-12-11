<img src="assets/logo.svg" alt="A red chevron ahead of a green chevron on a dark green square: failing tests run first." width="107">

# Frontrun

[![Gem Version](https://img.shields.io/gem/v/frontrun.svg)](https://rubygems.org/gems/frontrun) [![Test](https://github.com/dblock/frontrun-rb/actions/workflows/test.yml/badge.svg)](https://github.com/dblock/frontrun-rb/actions/workflows/test.yml) [![Lint](https://github.com/dblock/frontrun-rb/actions/workflows/lint.yml/badge.svg)](https://github.com/dblock/frontrun-rb/actions/workflows/lint.yml) [![Package](https://github.com/dblock/frontrun-rb/actions/workflows/package.yml/badge.svg)](https://github.com/dblock/frontrun-rb/actions/workflows/package.yml) [![Coverage Status](https://coveralls.io/repos/github/dblock/frontrun-rb/badge.svg?branch=master)](https://coveralls.io/github/dblock/frontrun-rb?branch=master)

[Run the tests most likely to fail](https://code.dblock.org/2026/12/06/run-the-tests-most-likely-to-fail.html) first, based on the code you changed and the tests that failed last time.

Frontrun drops into RSpec and Minitest. Add the gem, require it in your test helper, and keep running `rspec` or `rake test` as before. There is no separate step to build a coverage map, no command that picks the tests, and no service. Each normal run records what the next one needs. For JavaScript, use [frontrun-js](https://github.com/dblock/frontrun-js).

![A terminal running the RSpec demo: after a one-line change, Frontrun runs the four tests that cover it first, and they fail first.](demos/rspec/demo.gif)

## Installation

Paste this into your coding agent:

```text
Install Frontrun in this project: read https://raw.githubusercontent.com/dblock/frontrun-rb/master/docs/agents.md and follow it.
```

To install manually:

You need Ruby 3.3 or newer, Git, and either `rspec-core` 3.13 or Minitest 5 or 6.

```sh
bundle add frontrun --group test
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

Run your tests as usual. The tests that cover your changes and the tests that failed recently run first. See [How It Works](docs/how-it-works.md).

To run only the tests likely to fail, set `FRONTRUN_ONLY`:

```console
$ FRONTRUN_ONLY=likely bundle exec rspec
frontrun: running 4 of 10 tests: 4 cover changed lines.
```

See [Selecting Tests](docs/selecting-tests.md) for the choices, and for listing tests for another runner.

To watch it reorder a suite, follow the [RSpec](demos/rspec/README.md) or [Minitest](demos/minitest/README.md) demo.

## GitHub Actions

Keep `tmp/frontrun/` between builds, and save it even when tests fail. This workflow runs the likely tests first and stops at the first failure. When they pass, it runs everything, which records coverage for the next build.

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
  - run: bundle exec rspec --fail-fast
    env:
      FRONTRUN_ONLY: likely
  - run: bundle exec rspec
  - uses: actions/cache/save@v6
    if: always()
    with:
      path: tmp/frontrun
      key: frontrun-${{ github.run_id }}-${{ github.run_attempt }}
```

See [GitHub Actions](docs/github-actions.md) for how the cache works and for other strategies.

## Configuration

Frontrun needs no configuration. To change where it keeps data, which changes it ignores, and which changes run every test, see [Configuration](docs/configuration.md).

## Documentation

- [Installing With an Agent](docs/agents.md)
- [How It Works](docs/how-it-works.md)
- [Selecting Tests](docs/selecting-tests.md)
- [Configuration](docs/configuration.md)
- [GitHub Actions](docs/github-actions.md)
- [Limitations](docs/limitations.md)
- [RSpec Demo](demos/rspec/README.md)
- [Minitest Demo](demos/minitest/README.md)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md), [DESIGN.md](DESIGN.md), [RELEASING.md](RELEASING.md), [SECURITY.md](SECURITY.md), and [CHANGELOG.md](CHANGELOG.md).

## License

MIT License, see [LICENSE.txt](LICENSE.txt).
