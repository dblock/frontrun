# Selecting Tests

By default every test runs, with the ones most likely to fail first. To run fewer, set `FRONTRUN_ONLY` when you run your tests, or print a list for another runner with `frontrun list`.

## Run Tests Likely to Fail

`FRONTRUN_ONLY=likely` runs these tests and no others:

- Tests that cover a changed line.
- Tests in a new or changed test file.
- Tests that failed recently.

```console
$ FRONTRUN_ONLY=likely bundle exec rspec
frontrun: running 4 of 10 tests: 4 cover changed lines.
```

Use it to check a change before you push, or for a quick first step in CI.

## Run Tests Affected by Your Changes

`FRONTRUN_ONLY=affected` runs these tests and no others:

- Tests that cover a changed line.
- Tests in a new or changed test file.

It leaves out tests that failed recently but have nothing to do with your changes. Use it when you know about an unrelated failure and want to see only what your change breaks.

## Stop at the First Failure

Both selections run the tests most likely to fail first, so RSpec's `--fail-fast` stops at the first likely failure:

```sh
FRONTRUN_ONLY=likely bundle exec rspec --fail-fast
```

Without `FRONTRUN_ONLY`, `--fail-fast` still stops early in a broken build, and runs every test in a passing one.

## When Everything or Nothing Runs

- When no test covers a changed line and no test file changed, no test runs.
- Every test runs when there is no recorded run yet, or when a change is one of these:
  - a new Ruby file;
  - a changed file that is not Ruby;
  - a changed line that no test runs;
  - a file in `full_run`, such as `Gemfile.lock`.

Changes to `ignore` paths, such as Markdown files, never count. Frontrun prints why it runs every test.

## List Tests for Another Runner

`frontrun list` prints the tests in order for another runner, such as [parallel_tests](https://github.com/grosser/parallel_tests).

- It prints test files by default, or single tests in the runner's own format with `--format tests`.
- `--only likely` and `--only affected` pick the same tests as `FRONTRUN_ONLY`.
- `--explain` prints why each test is picked to standard error.

```console
$ bundle exec frontrun list --only likely --format tests
spec/shop/discount_spec.rb[1:2]
spec/shop/discount_spec.rb[1:3]
spec/shop/receipt_spec.rb[1:2]
spec/shop/cart_spec.rb[1:3]
```

`FRONTRUN_ONLY` selects tests inside your test run, and `frontrun list --only` prints them for another command to run.
