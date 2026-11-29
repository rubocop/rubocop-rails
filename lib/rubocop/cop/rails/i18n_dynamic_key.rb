# frozen_string_literal: true

module RuboCop
  module Cop
    module Rails
      # Checks that a translation lookup whose key isn't a literal passes
      # `raise: true` or a non-blank `default:`.
      #
      # A key isn't a literal when it is interpolated, or read from a variable,
      # a constant, an argument, or a method call. A `scope:` that isn't a
      # literal has the same effect. No static check can confirm that such a
      # key exists. A test finds a missing one only when it looks up that exact
      # key. Everywhere else, a missing key returns a placeholder in production
      # and raises nothing.
      #
      # `raise: true` makes a missing key raise at the call, and so does
      # `I18n.t!`. A `default:` gives the lookup copy to fall back to. A blank
      # `default:` doesn't count. `nil`, `false`, and a blank string return a
      # blank, and they also stop `raise: true` from raising. `[]` returns the
      # placeholder.
      #
      # The cop checks `I18n.t` and `I18n.translate`, their bang forms, and a
      # bare `t` or `translate` with one positional argument. An option counts
      # only after the last `**` splat, because the splat can override it.
      #
      # @example AllowRaise: true (default)
      #   # bad
      #   I18n.t("statuses.#{status}")
      #   t(STATUS_KEYS.fetch(status))
      #   t(:title, scope: [:pages, page])
      #   I18n.t("statuses.#{status}", default: nil)
      #   I18n.t("statuses.#{status}", raise: true, **options)
      #
      #   # good
      #   I18n.t('statuses.active')
      #   t(:title, scope: [:pages, :show])
      #   I18n.t("statuses.#{status}", raise: true)
      #   I18n.t!("statuses.#{status}")
      #   I18n.t("statuses.#{status}", default: status.humanize)
      #   I18n.t("statuses.#{status}", **options, raise: true)
      #
      # @example AllowRaise: false
      #   # bad
      #   I18n.t("statuses.#{status}", raise: true)
      #   I18n.t!("statuses.#{status}")
      #
      #   # good
      #   I18n.t("statuses.#{status}", default: status.humanize)
      #
      class I18nDynamicKey < Base
        MSG = 'Pass `raise: true` or a non-blank `default:` when the translation key is built at run time.'
        MSG_DEFAULT_ONLY = 'Pass a non-blank `default:` when the translation key is built at run time.'
        MSG_AFTER_SPLAT = 'Put it after the last `**` splat.'
        MSG_BLANK_DEFAULT = 'A blank `default:` returns before `raise: true` can raise.'
        RESTRICT_ON_SEND = %i[t translate t! translate!].freeze

        # @!method translation_lookup(node)
        def_node_matcher :translation_lookup, <<~PATTERN
          (send {nil? (const {nil? cbase} :I18n)} _ $_ $hash ?)
        PATTERN

        # @!method literal_key?(node)
        def_node_matcher :literal_key?, <<~PATTERN
          {str sym (array {str sym}+)}
        PATTERN

        # @!method scope_option(node)
        def_node_matcher :scope_option, <<~PATTERN
          (hash <(pair (sym :scope) $_) ...>)
        PATTERN

        # @!method raise_option?(node)
        def_node_matcher :raise_option?, <<~PATTERN
          (pair (sym :raise) true)
        PATTERN

        # @!method fallback_default_option?(node)
        def_node_matcher :fallback_default_option?, <<~'PATTERN'
          (pair (sym :default) !{nil false (str /\A\s*\z/) (array)})
        PATTERN

        # @!method blank_default_option?(node)
        def_node_matcher :blank_default_option?, <<~'PATTERN'
          (pair (sym :default) {nil false (str /\A\s*\z/)})
        PATTERN

        def on_send(node)
          translation_lookup(node) do |key, (options)|
            dynamic_node = dynamic_part(key, options)
            next if dynamic_node.nil? || settled?(node, options)

            add_offense(dynamic_node, message: offense_message(options))
          end
        end

        private

        def dynamic_part(key, options)
          return key unless literal_key?(key)

          scope = scope_option(options) if options
          scope if scope && !literal_key?(scope)
        end

        def settled?(node, options)
          return false if blank_default?(options)

          (allow_raise? && node.bang_method?) || trailing_options(options).any? { |option| settling_option?(option) }
        end

        def settling_option?(option)
          fallback_default_option?(option) || (allow_raise? && raise_option?(option))
        end

        def blank_default?(options)
          trailing_options(options).any? { |option| blank_default_option?(option) }
        end

        def splat?(options)
          return false unless options

          !options.children.all?(&:pair_type?)
        end

        def trailing_options(options)
          return [] unless options

          options.children.reverse.take_while(&:pair_type?)
        end

        def offense_message(options)
          messages = [allow_raise? ? MSG : MSG_DEFAULT_ONLY]
          messages << MSG_AFTER_SPLAT if splat?(options)
          messages << MSG_BLANK_DEFAULT if allow_raise? && blank_default?(options)
          messages.join(' ')
        end

        def allow_raise?
          cop_config.fetch('AllowRaise', true)
        end
      end
    end
  end
end
