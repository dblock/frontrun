# Working on Frontrun

Read [CONTRIBUTING.md](CONTRIBUTING.md) for setup, commands, tests, and PR rules, and [DESIGN.md](DESIGN.md) for the design. Frontrun orders and lists tests inside a project's own RSpec or Minitest run. It is not a test runner, a remote service, or a test sharding tool.

## Rules to Keep

- Code lives in these places:
  - The library is in `lib/frontrun/`, with the framework-neutral core apart from the adapters in `lib/frontrun/rspec/` and `lib/frontrun/minitest/`.
  - Specs are in `spec/`, and the real projects they run are in `spec/fixtures/`.
  - Demo projects with step-by-step READMEs are in `demos/`, and benchmarks are in `bench/`.
- Keep the demo READMEs' commands and output in step with `spec/integration/demos_spec.rb` and the actual behavior. Record `demo.gif` and `demo.mp4` again from `demo.tape` with VHS when the output changes, after committing the tape, and shrink them with `bundle exec rake demos`.
- Support Ruby 3.3 and newer, `rspec-core` 3.13, and Minitest 5 and 6. Add no runtime dependencies beyond the standard library and Git.
- Use only public RSpec, Minitest, and `Coverage` interfaces: `config.ordering_registry`, reporter listeners, `Minitest::Runnable.runnables`, `runnable_methods`, Minitest plugins, and `Coverage.peek_result`. DESIGN explains why RSpec ordering goes through the registry.
- Never clear, stop, or restart `Coverage`. SimpleCov shares the counters.
- Write the coverage map and baseline only after a full passing run on a clean working tree, and never under parallel_tests.
- When `--only` or `FRONTRUN_ONLY` cannot connect a change to tests, pick every test and say why. Never pick fewer tests in a way that could skip a failure.
- Keep test identities stable across edits elsewhere in a file: RSpec file and full description, Minitest `Class#method`.
- Without data, keep the framework's normal order and seed.
- Keep `bundle exec rake bench` working when behavior changes, including its checks. For a performance change, report the benchmark numbers before and after, measured on the same machine.
- Test behavior with real RSpec and Minitest runs of fixture projects in subprocesses, not mocks alone. Aim for close to full line and branch coverage of `lib/`.

## Safety

- Do not merge, publish, dispatch the Release workflow, or create release tags without authorization. Releases run only through `.github/workflows/release.yml` with ruby-gem-release; `rake release` is disabled. Keep the ruby-gem-release gem and the workflow's `@v<version>` tag in step. See RELEASING.
- Never force-push `master`.
- Preserve unrelated changes, and never discard work to clean up.
