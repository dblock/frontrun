# Installing Frontrun with an Agent

Follow these steps in the project that should use Frontrun.

1. Check the requirements: Ruby 3.3 or newer, Git, a `Gemfile`, and either `rspec-core` 3.13 or newer, or Minitest 5 or 6. Stop and tell the user if one is missing. Frontrun adds no other dependencies.
2. Add the `frontrun` gem to the test group of the `Gemfile`, with `bundle add frontrun --group test`. It is published on [RubyGems](https://rubygems.org/gems/frontrun). Do not change other gems.
3. Require Frontrun in the test helper, after SimpleCov if the project uses it, and before the code under test. For RSpec, add `require 'frontrun/rspec'` to `spec/spec_helper.rb`. For Minitest, add `require 'frontrun/minitest'` to `test/test_helper.rb`, after `require 'minitest/autorun'`.
4. Make sure Git ignores the data folder `tmp/frontrun`. Many projects already ignore `/tmp/`. If the project sets `dir` in `config/frontrun.yml`, ignore that folder instead.
5. Commit the change, then run the full test suite once with `FRONTRUN_ONLY` unset, for example `bundle exec rspec` or `bundle exec rake test`. Then run `bundle exec frontrun status`. When every test passed, it prints a `Baseline:` line with the commit and the number of tests, and the data folder holds `baseline.json`, `coverage.json.gz`, and `history.json`. If the baseline says `none`, tell the user what the run and `status` printed, and stop.
6. Add the section below to `AGENTS.md`, or to `CLAUDE.md` if that is the file the project uses, and commit it.
7. Tell the user what you added, and which command runs only the likely tests.

## Section to Add

Replace `bundle exec rspec` with the project's own test command, such as `bundle exec rake test`.

```markdown
## Testing With Frontrun

This project uses Frontrun, which runs the tests most likely to fail first.

- While you work, run only the tests your change can affect: `FRONTRUN_ONLY=likely bundle exec rspec`. Frontrun prints `frontrun: running 4 of 10 tests: 4 cover changed lines.` When it cannot connect a change to tests, it runs every test and says why. `FRONTRUN_ONLY=affected` leaves out tests that only failed recently.
- A selected run is fast feedback, not proof. Commit your change, then run the full suite with `FRONTRUN_ONLY` unset before you push.
- Frontrun records what each test runs only during a full passing run on a clean working tree, so the commit and the full run also keep the next selected run accurate. `bundle exec frontrun status` shows the recorded baseline.
- Do not delete `tmp/frontrun`, and do not set `FRONTRUN=0`.
- Runs that filter tests, such as `rspec spec/models/user_spec.rb`, `--tag`, `-e`, or `rake test TEST=...` and `TESTOPTS=--name=...`, never replace the recorded data.
```
