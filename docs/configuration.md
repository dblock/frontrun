# Configuration

Settings go in `config/frontrun.yml`. To keep them elsewhere, set `FRONTRUN_CONFIG` to the file's path. These are the defaults:

```yaml
dir: tmp/frontrun          # where the data lives
record: true               # record coverage on full passing runs
failed_runs: 1             # a test failed recently if it failed in this many last runs
ignore: ['**/*.md', 'docs/**/*']
full_run: ['Gemfile', 'Gemfile.lock', '*.gemspec', '.rspec']
framework: rspec           # rspec or minitest, detected from spec/ or test/
test_files: ['spec/**/*_spec.rb']
```

Changes to `ignore` paths are ignored. Changes to `full_run` paths, or to the configuration file itself, make `FRONTRUN_ONLY` and `--only` pick every test.

## Environment

| Variable               | Effect                                  |
| ---                    | ---                                     |
| `FRONTRUN=0`           | Turns Frontrun off.                     |
| `FRONTRUN_RECORD=0`    | Records failures but not coverage.      |
| `FRONTRUN_DIR`         | Overrides `dir`.                        |
| `FRONTRUN_FAILED_RUNS` | Overrides `failed_runs`.                |
| `FRONTRUN_CONFIG`      | Overrides `config/frontrun.yml`.        |
| `FRONTRUN_ONLY`        | Runs only `likely` or `affected` tests. |

`FRONTRUN=0` runs the suite in its normal order, while `FRONTRUN_RECORD=0` keeps the order but leaves the coverage map as it is.
