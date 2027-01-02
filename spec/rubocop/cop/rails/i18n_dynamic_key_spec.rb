# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Rails::I18nDynamicKey, :config do
  it 'registers an offense when the key is an interpolated string' do
    expect_offense(<<~RUBY)
      I18n.t("statuses.\#{status}")
             ^^^^^^^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when the key is an interpolated symbol' do
    expect_offense(<<~RUBY)
      I18n.t(:"statuses.\#{status}")
             ^^^^^^^^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when the key is read from a constant' do
    expect_offense(<<~RUBY)
      I18n.t(STATUS_KEY)
             ^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
      I18n.t(STATUS_KEYS.fetch(status))
             ^^^^^^^^^^^^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when the key is held in a variable' do
    expect_offense(<<~RUBY)
      key = 'statuses.active'
      I18n.t(key)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when the key is passed in as an argument' do
    expect_offense(<<~RUBY)
      def label(key)
        I18n.t(key, count: 1)
               ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
      end
    RUBY
  end

  it 'registers an offense for the bare helper, the long name, and the top-level constant' do
    expect_offense(<<~RUBY)
      t(key)
        ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
      translate(key)
                ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
      I18n.translate(key)
                     ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
      ::I18n.t(key)
               ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when an array of keys holds one that is not a literal' do
    expect_offense(<<~RUBY)
      t([:title, key])
        ^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when `scope:` is not a literal' do
    expect_offense(<<~RUBY)
      t(:title, scope: [:pages, page])
                       ^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
      I18n.t(:title, scope: "pages.\#{page}")
                            ^^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when options are forwarded with a named splat' do
    expect_offense(<<~RUBY)
      def status_label(key, **options)
        I18n.t("statuses.\#{key}", **options)
               ^^^^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. Put it after the last `**` splat.
      end
    RUBY
  end

  it 'registers an offense when options are forwarded with an anonymous splat', :ruby32 do
    expect_offense(<<~RUBY)
      def status_label(key, **)
        I18n.t("statuses.\#{key}", **)
               ^^^^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. Put it after the last `**` splat.
      end
    RUBY
  end

  it 'registers an offense when an option comes before a splat that can override it', :ruby32 do
    expect_offense(<<~RUBY)
      def status_label(key, **) = I18n.t("statuses.\#{key}", raise: true, **)
                                         ^^^^^^^^^^^^^^^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. Put it after the last `**` splat.
      I18n.t(key, raise: true, **options)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. Put it after the last `**` splat.
      I18n.t(key, **defaults, raise: true, **options)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. Put it after the last `**` splat.
      I18n.t(key, default: status.humanize, **options)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. Put it after the last `**` splat.
    RUBY
  end

  it 'registers an offense when using `raise: false`' do
    expect_offense(<<~RUBY)
      I18n.t(key, raise: false)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when `default:` is an empty array' do
    expect_offense(<<~RUBY)
      I18n.t(key, default: [])
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.
    RUBY
  end

  it 'registers an offense when `default:` returns a blank' do
    expect_offense(<<~RUBY)
      I18n.t(key, default: nil)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. A blank `default:` returns before `raise: true` can raise.
      I18n.t(key, default: false)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. A blank `default:` returns before `raise: true` can raise.
      I18n.t(key, default: '')
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. A blank `default:` returns before `raise: true` can raise.
      I18n.t(key, default: ' ')
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. A blank `default:` returns before `raise: true` can raise.
    RUBY
  end

  it 'registers an offense when `raise: true` sits beside a `default:` that returns a blank' do
    expect_offense(<<~RUBY)
      I18n.t(key, raise: true, default: nil)
             ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. A blank `default:` returns before `raise: true` can raise.
      I18n.t!(key, default: '')
              ^^^ Pass `raise: true` or a non-blank `default:` when the translation key is built at run time. A blank `default:` returns before `raise: true` can raise.
    RUBY
  end

  it 'does not register an offense when the key and scope are literals' do
    expect_no_offenses(<<~RUBY)
      I18n.t('statuses.active', count: 2)
      I18n.t(:active, scope: 'statuses')
      t(:title, scope: [:pages, :show])
      t('.title')
      t([:title, :subtitle])
      I18n.t(%w[statuses.active statuses.archived])
    RUBY
  end

  it 'does not register an offense when the lookup passes `raise: true`' do
    expect_no_offenses(<<~RUBY)
      I18n.t("statuses.\#{status}", raise: true)
      t(key, raise: true)
      t(:title, scope: [:pages, page], raise: true)
      I18n.t(key, **options, raise: true, count: 1)
      I18n.t(key, raise: true, default: [])
    RUBY
  end

  it 'does not register an offense when `raise: true` follows an anonymous splat', :ruby32 do
    expect_no_offenses(<<~RUBY)
      def status_label(key, **)
        I18n.t("statuses.\#{key}", **, raise: true)
      end
    RUBY
  end

  it 'does not register an offense when using the bang method' do
    expect_no_offenses(<<~RUBY)
      I18n.t!("statuses.\#{status}")
      I18n.translate!(key, count: 1)
    RUBY
  end

  it 'does not register an offense when the lookup passes a non-blank `default:`' do
    expect_no_offenses(<<~RUBY)
      I18n.t("statuses.\#{status}", default: status.humanize)
      I18n.t(key, default: :'statuses.unknown')
      I18n.t(key, default: 'Unknown')
      I18n.t(key, default: [:'statuses.unknown', 'Unknown'])
    RUBY
  end

  it 'does not register an offense for `t` on another receiver' do
    expect_no_offenses(<<~RUBY)
      table.t(column)
    RUBY
  end

  it 'does not register an offense for a bare `translate` with two positional arguments' do
    expect_no_offenses(<<~RUBY)
      translate(x, y) { stroke_circle [0, 0], 10 }
    RUBY
  end

  it 'does not register an offense for other `I18n` methods or other bare calls' do
    expect_no_offenses(<<~RUBY)
      I18n.l(created_at, format: :short)
      I18n.exists?(key)
      I18n.with_locale(locale) { render }
      format(value)
    RUBY
  end

  context 'when `AllowRaise: false`' do
    let(:cop_config) { { 'AllowRaise' => false } }

    it 'registers an offense when the lookup passes `raise: true`' do
      expect_offense(<<~RUBY)
        I18n.t("statuses.\#{status}", raise: true)
               ^^^^^^^^^^^^^^^^^^^^ Pass a non-blank `default:` when the translation key is built at run time.
      RUBY
    end

    it 'registers an offense when using the bang method' do
      expect_offense(<<~RUBY)
        I18n.t!("statuses.\#{status}")
                ^^^^^^^^^^^^^^^^^^^^ Pass a non-blank `default:` when the translation key is built at run time.
      RUBY
    end

    it 'registers an offense when the lookup passes neither option' do
      expect_offense(<<~RUBY)
        I18n.t("statuses.\#{status}")
               ^^^^^^^^^^^^^^^^^^^^ Pass a non-blank `default:` when the translation key is built at run time.
        I18n.t(key, default: nil)
               ^^^ Pass a non-blank `default:` when the translation key is built at run time.
      RUBY
    end

    it 'does not register an offense when the lookup passes a non-blank `default:`' do
      expect_no_offenses(<<~RUBY)
        I18n.t("statuses.\#{status}", default: status.humanize)
        I18n.t("statuses.\#{status}", raise: true, default: status.humanize)
        I18n.t!("statuses.\#{status}", default: status.humanize)
      RUBY
    end
  end
end
