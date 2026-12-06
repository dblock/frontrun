# Frontrun

[![Test](https://github.com/dblock/frontrun/actions/workflows/test.yml/badge.svg)](https://github.com/dblock/frontrun/actions/workflows/test.yml) [![Lint](https://github.com/dblock/frontrun/actions/workflows/lint.yml/badge.svg)](https://github.com/dblock/frontrun/actions/workflows/lint.yml) [![Package](https://github.com/dblock/frontrun/actions/workflows/package.yml/badge.svg)](https://github.com/dblock/frontrun/actions/workflows/package.yml) [![Coverage Status](https://coveralls.io/repos/github/dblock/frontrun/badge.svg?branch=master)](https://coveralls.io/github/dblock/frontrun?branch=master)

Run the tests most likely to fail first, based on the code you changed and the tests that failed last time. Frontrun plugs into RSpec and Minitest, and lists the likely tests for other runners.

## Installation

Frontrun requires Ruby 3.3 or newer. It has not been published yet.

```ruby
group :test do
  gem 'frontrun', github: 'dblock/frontrun'
end
```

## Usage

Usage is not implemented yet. See [DESIGN.md](DESIGN.md) for the planned behavior.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md), [DESIGN.md](DESIGN.md), [RELEASING.md](RELEASING.md), [SECURITY.md](SECURITY.md), and [CHANGELOG.md](CHANGELOG.md).

## License

MIT License, see [LICENSE.txt](LICENSE.txt).
