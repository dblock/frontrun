# Demos

Two complete projects show Frontrun reordering a real test suite. Both test the same small shop library, with a cart, a discount, tax, and a receipt, across four test files.

- [RSpec](rspec/README.md)
- [Minitest](minitest/README.md)

Each demo loads Frontrun from this checkout with `path: '../..'`, so it runs the code you are looking at. Run the steps in a clean checkout: Frontrun records coverage only when the project's files have no uncommitted changes. Each demo ignores its own `Gemfile.lock` and `tmp/`, where Frontrun keeps its data.

Each demo has a recording, `demo.gif` and `demo.mp4`, made with [VHS](https://github.com/charmbracelet/vhs) from its `demo.tape`. To record it again, commit any changes so the demo is clean, then run `vhs demo.tape` in the demo's folder.
