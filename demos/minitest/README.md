# Minitest Demo

A small shop library with ten Minitest tests, set up as the main README describes: `test/test_helper.rb` requires `frontrun/minitest` before the library. `A=-v` prints each test so you can see the order.

![Frontrun running the Minitest demo](demo.gif)

The recording ([MP4](demo.mp4)) runs the suite once, then breaks the discount. `FRONTRUN_ONLY=likely` runs only the tests that cover the broken line, and they fail. The whole suite runs them first. After the fix, all the tests pass, and the ones that just failed run first. Each line shows the test, its time in seconds, and its result: `.` for a pass and `F` for a failure. The recording keeps only those lines and the messages from Frontrun.

## Setup

From a clean checkout of Frontrun:

```sh
cd demos/minitest
bundle install
```

## 1. Record a Baseline

Run the whole suite once. Because it passes on a clean working tree, Frontrun records which lines each test runs.

```sh
bundle exec rake test A=-v
bundle exec frontrun status
```

```text
Data: tmp/frontrun.
Framework: minitest.
Baseline: f50f3d3868cd from 2026-12-06T21:59:47Z with Ruby 4.0.9, 10 tests.
History: 10 tests, 0 failed recently.
Changes: 0 files changed, 0 tests cover changed lines, 0 test files changed.
Likely: tests in tiers 1 to 4, or 1 to 3 when affected.
```

The tests still run in random order, because nothing has changed yet.

## 2. Break a Line

Make the discount 20% instead of 10%:

```sh
sed -i.bak 's|subtotal / 10|subtotal / 5|' lib/shop/discount.rb && rm lib/shop/discount.rb.bak
bundle exec frontrun list --only likely --format tests --explain
```

```text
3  test/shop/discount_test.rb:test_takes_ten_percent_off_orders_of_one_hundred  covers a changed line
3  test/shop/discount_test.rb:test_takes_ten_percent_off_larger_orders  covers a changed line
3  test/shop/cart_test.rb:test_discounts_large_orders  covers a changed line
3  test/shop/receipt_test.rb:test_totals_with_discount_and_tax  covers a changed line
```

The changed line is in `lib/shop/discount.rb`, but tests in three files run it. Run only the likely tests:

```sh
FRONTRUN_ONLY=likely bundle exec rake test A=-v
```

```text
frontrun: running 4 of 10 tests: 4 cover changed lines.
DiscountTest#test_takes_ten_percent_off_larger_orders = 0.00 s = F
DiscountTest#test_takes_ten_percent_off_orders_of_one_hundred = 0.00 s = F
CartTest#test_discounts_large_orders = 0.00 s = F
ReceiptTest#test_totals_with_discount_and_tax = 0.00 s = F
```

All four fail. Run the whole suite:

```sh
bundle exec rake test A=-v
```

```text
DiscountTest#test_takes_ten_percent_off_orders_of_one_hundred = 0.00 s = F
DiscountTest#test_takes_ten_percent_off_larger_orders = 0.00 s = F
DiscountTest#test_takes_nothing_off_small_orders = 0.00 s = .
CartTest#test_discounts_large_orders = 0.00 s = F
CartTest#test_adds_up_prices = 0.00 s = .
CartTest#test_adds_items = 0.00 s = .
ReceiptTest#test_totals_with_discount_and_tax = 0.00 s = F
ReceiptTest#test_lists_items = 0.00 s = .
TaxTest#test_charges_the_rate = 0.00 s = .
TaxTest#test_rounds_to_the_cent = 0.00 s = .
```

Each class that runs the changed line goes first, and within it the tests that run the line go first and fail. `test_takes_nothing_off_small_orders` returns before reaching that line, and `TaxTest` runs last.

## 3. Fix It

Undo the change. Nothing has changed now, but the tests that just failed are in the history Frontrun keeps:

```sh
git checkout -- lib/shop/discount.rb
bundle exec frontrun list --only likely --format tests --explain
```

```text
4  test/shop/discount_test.rb:test_takes_ten_percent_off_larger_orders  failed recently
4  test/shop/cart_test.rb:test_discounts_large_orders  failed recently
4  test/shop/receipt_test.rb:test_totals_with_discount_and_tax  failed recently
4  test/shop/discount_test.rb:test_takes_ten_percent_off_orders_of_one_hundred  failed recently
```

Run again, and they go first in their classes, which run before `TaxTest`:

```sh
bundle exec rake test A=-v
```

```text
CartTest#test_discounts_large_orders = 0.00 s = .
CartTest#test_adds_items = 0.00 s = .
CartTest#test_adds_up_prices = 0.00 s = .
ReceiptTest#test_totals_with_discount_and_tax = 0.00 s = .
ReceiptTest#test_lists_items = 0.00 s = .
DiscountTest#test_takes_ten_percent_off_larger_orders = 0.00 s = .
DiscountTest#test_takes_ten_percent_off_orders_of_one_hundred = 0.00 s = .
DiscountTest#test_takes_nothing_off_small_orders = 0.00 s = .
TaxTest#test_rounds_to_the_cent = 0.00 s = .
TaxTest#test_charges_the_rate = 0.00 s = .
```

This run passes, so the history clears, and the next run goes back to random order. Set `FRONTRUN_FAILED_RUNS` to remember failures for more runs.

## 4. Change a Test

Edit a test file, and its tests run first:

```sh
sed -i.bak 's/test_charges_the_rate/test_charges_eight_percent/' test/shop/tax_test.rb && rm test/shop/tax_test.rb.bak
bundle exec frontrun list --only likely --explain
```

```text
2  test/shop/tax_test.rb  is in a new or changed test file
```

## Reset

```sh
git checkout -- .
rm -rf tmp/frontrun
```

The first number on each line of `--explain` is the tier. See [Usage](../../README.md#usage) for all five.
