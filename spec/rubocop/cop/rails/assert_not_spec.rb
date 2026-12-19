# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Rails::AssertNot, :config do
  it 'registers an offense and corrects using `assert !`' do
    expect_offense(<<~RUBY)
      assert !foo
      ^^^^^^^^^^^ Prefer `assert_not` over `assert !`.
    RUBY

    expect_correction(<<~RUBY)
      assert_not foo
    RUBY
  end

  it 'registers an offense and corrects using `assert !` with a failure message' do
    expect_offense(<<~RUBY)
      assert !foo, 'a failure message'
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Prefer `assert_not` over `assert !`.
    RUBY

    expect_correction(<<~RUBY)
      assert_not foo, 'a failure message'
    RUBY
  end

  it 'registers an offense and corrects using `assert !` with a more complex value' do
    expect_offense(<<~RUBY)
      assert !foo.bar(baz)
      ^^^^^^^^^^^^^^^^^^^^ Prefer `assert_not` over `assert !`.
    RUBY

    expect_correction(<<~RUBY)
      assert_not foo.bar(baz)
    RUBY
  end

  it 'autocorrects `assert !` with extra spaces' do
    expect_offense(<<~RUBY)
      assert   !  foo
      ^^^^^^^^^^^^^^^ Prefer `assert_not` over `assert !`.
    RUBY

    expect_correction(<<~RUBY)
      assert_not foo
    RUBY
  end

  it 'autocorrects `assert !` with parentheses' do
    expect_offense(<<~RUBY)
      assert(!foo)
      ^^^^^^^^^^^^ Prefer `assert_not` over `assert !`.
    RUBY

    expect_correction(<<~RUBY)
      assert_not(foo)
    RUBY
  end

  it 'corrects a multiline call with a negated argument' do
    expect_offense(<<~RUBY)
      assert(
      ^^^^^^^ Prefer `assert_not` over `assert !`.
        !ready?,
        'not ready'
      )
    RUBY

    expect_correction(<<~RUBY)
      assert_not(
        ready?,
        'not ready'
      )
    RUBY
  end

  it 'preserves a comment before a multiline negated argument' do
    expect_offense(<<~RUBY)
      assert(
      ^^^^^^^ Prefer `assert_not` over `assert !`.
        # Check that the job is not ready.
        ! ready?
      )
    RUBY

    expect_correction(<<~RUBY)
      assert_not(
        # Check that the job is not ready.
        ready?
      )
    RUBY
  end

  it 'does not register an offense for an explicit call to `!`' do
    expect_no_offenses(<<~RUBY)
      assert(ready.!)
    RUBY
  end

  it 'does not correct a command call with a negated hash argument' do
    expect_offense(<<~RUBY)
      assert !{ready: true}
      ^^^^^^^^^^^^^^^^^^^^^ Prefer `assert_not` over `assert !`.
    RUBY

    expect_no_corrections
  end

  it 'does not correct a command call when the operand starts on the next line' do
    expect_offense(<<~RUBY)
      assert !
      ^^^^^^^^ Prefer `assert_not` over `assert !`.
        ready?
    RUBY

    expect_no_corrections
  end

  it 'does not register an offense when using `assert_not`' do
    expect_no_offenses(<<~RUBY)
      assert_not foo
    RUBY
  end
end
