# How It Works

Each full passing run on a clean working tree records which lines each test runs into `tmp/frontrun/`. Every run records which tests failed.

The next run starts with the tests most likely to fail, in this order:

- Tests that cover a changed line and failed recently.
- Tests in a new or changed test file.
- Other tests that cover a changed line.
- Other tests that failed recently.

The rest run after them. Changes are everything since the last full passing run: later commits, uncommitted edits, and new files. A test failed recently if it failed in the last run, or in more runs with `failed_runs` in [Configuration](configuration.md).

Within each of these groups, shorter tests run first, and the random seed breaks ties. RSpec runs an example group, and Minitest a test class, as a unit, so a group moves up with its most likely test. Without data, the order is the framework's own.

`bundle exec frontrun status` describes the data and the changes. See [Selecting Tests](selecting-tests.md) to run only some tests, and [Limitations](limitations.md) for when Frontrun records nothing.
