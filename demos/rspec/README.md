# RSpec Demo

A small shop library with ten RSpec examples, set up as the main README describes: `spec/spec_helper.rb` requires `frontrun/rspec` before the library, and `.rspec` prints each example so you can see the order.

![Frontrun running the RSpec demo](demo.gif)

The recording ([MP4](demo.mp4)) runs the suite once, then breaks the discount. `FRONTRUN_ONLY=likely` runs only the examples that cover the broken line, and they fail. The whole suite runs them first. After the fix, all the examples pass, and the ones that just failed run first.

## Setup

From a clean checkout of Frontrun:

```sh
cd demos/rspec
bundle install
```

## 1. Record a Baseline

Run the whole suite once. Because it passes on a clean working tree, Frontrun records which lines each example runs.

```sh
bundle exec rspec
bundle exec frontrun status
```

```text
Data: tmp/frontrun.
Framework: rspec.
Baseline: f50f3d3868cd from 2026-12-06T21:59:26Z with Ruby 4.0.9, 10 tests.
History: 10 tests, 0 failed recently.
Changes: 0 files changed, 0 tests cover changed lines, 0 test files changed.
Likely: tests in tiers 1 to 4, or 1 to 3 when affected.
```

The examples still run in random order, because nothing has changed yet.

## 2. Break a Line

Make the discount 20% instead of 10%:

```sh
sed -i.bak 's|subtotal / 10|subtotal / 5|' lib/shop/discount.rb && rm lib/shop/discount.rb.bak
bundle exec frontrun list --only likely --explain
```

```text
3  spec/shop/cart_spec.rb  covers a changed line
3  spec/shop/receipt_spec.rb  covers a changed line
3  spec/shop/discount_spec.rb  covers a changed line
```

The changed line is in `lib/shop/discount.rb`, but examples in three files run it. Run only the likely examples:

```sh
FRONTRUN_ONLY=likely bundle exec rspec
```

```text
frontrun: running 4 of 10 tests: 4 cover changed lines.

Shop::Discount
  takes 10% off larger orders (FAILED - 1)
  takes 10% off orders of 100.00 (FAILED - 2)

Shop::Receipt
  totals with discount and tax (FAILED - 3)

Shop::Cart
  discounts large orders (FAILED - 4)
```

All four fail. Run the whole suite:

```sh
bundle exec rspec
```

```text
Shop::Cart
  discounts large orders (FAILED - 1)
  adds items
  adds up prices

Shop::Receipt
  totals with discount and tax (FAILED - 2)
  lists items

Shop::Discount
  takes 10% off larger orders (FAILED - 3)
  takes 10% off orders of 100.00 (FAILED - 4)
  takes nothing off small orders

Shop::Tax
  charges the rate
  rounds to the cent
```

The four examples that run the changed line go first, and all four fail. "takes nothing off small orders" returns before reaching that line, so it runs after them, and `Shop::Tax` runs last. With `--fail-fast`, the run stops at the first example.

## 3. Fix It

The failures are now in the history Frontrun keeps, so these examples rank highest of all:

```sh
bundle exec frontrun list --only likely --format tests --explain
```

```text
1  spec/shop/discount_spec.rb[1:2]  covers a changed line and failed recently
1  spec/shop/discount_spec.rb[1:3]  covers a changed line and failed recently
1  spec/shop/receipt_spec.rb[1:2]  covers a changed line and failed recently
1  spec/shop/cart_spec.rb[1:3]  covers a changed line and failed recently
```

Undo the change and run again. Nothing has changed now, but the examples that just failed still run first in their groups, and their groups run before `Shop::Tax`:

```sh
git checkout -- lib/shop/discount.rb
bundle exec rspec
```

```text
Shop::Receipt
  totals with discount and tax
  lists items

Shop::Discount
  takes 10% off larger orders
  takes 10% off orders of 100.00
  takes nothing off small orders

Shop::Cart
  discounts large orders
  adds up prices
  adds items

Shop::Tax
  rounds to the cent
  charges the rate
```

This run passes, so the history clears, and the next run goes back to random order. Set `FRONTRUN_FAILED_RUNS` to remember failures for more runs.

## 4. Change a Spec

Edit a spec file, and its examples run first:

```sh
sed -i.bak "s/it 'charges the rate'/it 'charges 8%'/" spec/shop/tax_spec.rb && rm spec/shop/tax_spec.rb.bak
bundle exec frontrun list --only likely --explain
```

```text
2  spec/shop/tax_spec.rb  is in a new or changed test file
```

## Reset

```sh
git checkout -- .
rm -rf tmp/frontrun
```

The first number on each line of `--explain` is the tier. See [Usage](../../README.md#usage) for all five.
