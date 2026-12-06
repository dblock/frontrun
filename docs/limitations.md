# Limitations

- Frontrun must load before the code under test, since code loaded earlier is not measured. SimpleCov must load before Frontrun.
- Coverage is recorded only by a full passing run on a clean working tree. A run with `FRONTRUN_ONLY`, a filtered run, or a failing run records failures but not coverage.
- With coverage in a mode without line counts, such as SimpleCov's `oneshot_lines`, Frontrun warns and records no coverage.
- A Minitest class that runs in parallel turns coverage off for the run.
- Under parallel_tests, detected by `TEST_ENV_NUMBER` or `PARALLEL_TEST_GROUPS`, each process orders its own tests and writes nothing. With `FRONTRUN_ONLY`, each process runs the selected tests among its own.
- Renaming a test resets its history. Minitest::Spec numbers anonymous `it` blocks, so adding one renumbers those after it.
