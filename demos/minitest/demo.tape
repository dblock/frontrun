# Records demo.gif and demo.mp4. Run `vhs demo.tape` in this folder, on a clean checkout.
Output "demo.gif"
Output "demo.mp4"

Set Shell "bash"
Set FontSize 20
Set Width 1440
Set Height 1020
Set Margin 30
Set MarginFill "#1e1e2e"
Set Padding 20
Set TypingSpeed 35ms
Set Theme "Catppuccin Mocha"

Hide
Type "unset BUNDLE_GEMFILE RUBYOPT && export PS1='$ ' && bundle install --quiet && rm -rf tmp/frontrun && clear"
Enter
Sleep 5s
Show

Type "# A full passing run records which lines each test runs."
Enter
Type "bundle exec rake test A=-v 2>&1 | grep -E ' s = |^frontrun'"
Enter
Sleep 6s

Hide
Type "clear"
Enter
Sleep 500ms
Show

Type "# Break the discount: 20% instead of 10%."
Enter
Type "sed -i '' 's|subtotal / 10|subtotal / 5|' lib/shop/discount.rb"
Enter
Type "git diff --color -U0 lib | tail -2"
Enter
Sleep 2s
Type "bundle exec rake test A=-v 2>&1 | grep -E ' s = |^frontrun'"
Enter
Sleep 4s
Type "# Frontrun ran the tests that cover the changed line first: they're the ones that failed."
Enter
Sleep 6s

Hide
Type "clear"
Enter
Sleep 500ms
Show

Type "# Undo it, and run all the tests."
Enter
Type "git checkout -- lib/shop/discount.rb"
Enter
Type "bundle exec rake test A=-v 2>&1 | grep -E ' s = |^frontrun'"
Enter
Sleep 4s
Type "# Fixed: all the tests pass. The tests that just failed ran first."
Enter
Sleep 6s

Hide
Type "git checkout -- lib/shop/discount.rb"
Enter
Sleep 1s
