# frozen_string_literal: true

# Runs the steps in demos/*/README.md against copies of the demo projects.
RSpec.describe 'Demos' do
  let(:project) { FixtureProject.new(framework, source: 'demos') }

  after { project.remove }

  def break_discount
    project.edit('lib/shop/discount.rb') { |source| source.sub('subtotal / 10', 'subtotal / 5') }
  end

  def likely(*args)
    project.frontrun('list', '--only', 'likely', *args).out.lines(chomp: true)
  end

  def expect_only(result, tests)
    expect(result.err).to include('frontrun: running 4 of 10 tests: 4 cover changed lines.')
    expect(result.out).to include(*tests)
  end

  # The groups that ran, in order, each with its tests in order.
  def expect_first(order, tests, last:)
    expect(order.keys.last).to eq(last)
    order.each_value do |names|
      expect(names.take_while { |name| tests.include?(name) }).to match_array(names & tests)
    end
    expect(tests).to include(order.values.first.first)
  end

  context 'with RSpec' do
    let(:framework) { 'rspec' }
    let(:covering) do
      ['discounts large orders', 'totals with discount and tax', 'takes 10% off larger orders', 'takes 10% off orders of 100.00']
    end

    def run
      project.rspec.out.lines(chomp: true).slice_before(/\AShop::/).select { |lines| lines.first.start_with?('Shop::') }
             .to_h { |group, *examples| [group, examples.grep(/\A  \S/).map { |line| line.strip.sub(/ \(FAILED - \d+\)\z/, '') }] }
    end

    it 'runs the examples that cover a broken line first, then the ones that failed' do
      expect(run.values.flatten.size).to eq(10)
      break_discount
      expect(likely).to contain_exactly('spec/shop/cart_spec.rb', 'spec/shop/receipt_spec.rb', 'spec/shop/discount_spec.rb')
      expect_only(project.rspec(env: { 'FRONTRUN_ONLY' => 'likely' }), ['4 examples, 4 failures'])
      expect_first(run, covering, last: 'Shop::Tax')
      project.git('checkout', '--', 'lib/shop/discount.rb')
      expect_first(run, covering, last: 'Shop::Tax')
      project.edit('spec/shop/tax_spec.rb') { |source| source.sub("it 'charges the rate'", "it 'charges 8%'") }
      expect(likely).to eq(['spec/shop/tax_spec.rb'])
    end
  end

  context 'with Minitest' do
    let(:framework) { 'minitest' }
    let(:covering) do
      %w[test_discounts_large_orders test_totals_with_discount_and_tax
         test_takes_ten_percent_off_larger_orders test_takes_ten_percent_off_orders_of_one_hundred]
    end

    def run
      lines = project.minitest('-v').out.scan(/^(\w+)#(\w+) = /)
      lines.group_by(&:first).transform_values { |tests| tests.map(&:last) }
    end

    it 'runs the tests that cover a broken line first, then the ones that failed' do
      expect(run.values.flatten.size).to eq(10)
      break_discount
      expect(likely).to contain_exactly('test/shop/cart_test.rb', 'test/shop/receipt_test.rb', 'test/shop/discount_test.rb')
      expect_only(project.minitest(env: { 'FRONTRUN_ONLY' => 'likely' }), ['4 runs, 4 assertions, 4 failures'])
      expect_first(run, covering, last: 'TaxTest')
      project.git('checkout', '--', 'lib/shop/discount.rb')
      expect_first(run, covering, last: 'TaxTest')
      project.edit('test/shop/tax_test.rb') { |source| source.sub('test_charges_the_rate', 'test_charges_eight_percent') }
      expect(likely).to eq(['test/shop/tax_test.rb'])
    end
  end
end
