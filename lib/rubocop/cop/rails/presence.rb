# frozen_string_literal: true

module RuboCop
  module Cop
    module Rails
      # Checks code that can be written more easily using
      # `Object#presence` defined by Active Support.
      #
      # @example
      #   # bad
      #   a.present? ? a : nil
      #
      #   # bad
      #   !a.present? ? nil : a
      #
      #   # bad
      #   a.blank? ? nil : a
      #
      #   # bad
      #   !a.blank? ? a : nil
      #
      #   # good
      #   a.presence
      #
      # @example
      #   # bad
      #   a.present? ? a : b
      #
      #   # bad
      #   !a.present? ? b : a
      #
      #   # bad
      #   a.blank? ? b : a
      #
      #   # bad
      #   !a.blank? ? a : b
      #
      #   # good
      #   a.presence || b
      #
      # @example
      #   # bad
      #   a.present? ? a.foo : nil
      #
      #   # bad
      #   !a.present? ? nil : a.foo
      #
      #   # bad
      #   a.blank? ? nil : a.foo
      #
      #   # bad
      #   !a.blank? ? a.foo : nil
      #
      #   # good
      #   a.presence&.foo
      #
      # @example
      #   # good
      #   a.present? ? a[1] : nil
      #
      #   # good
      #   a[:key] = value if a.present?
      #
      #   # good
      #   a.present? ? a > 1 : nil
      #
      #   # good
      #   a <= 0 if a.present?
      #
      #   # good
      #   a << "bar" if a.present?
      class Presence < Base
        include RangeHelp
        extend AutoCorrector

        MSG = 'Use `%<prefer>s` instead of `%<current>s`.'

        def_node_matcher :redundant_receiver_and_other, <<~PATTERN
          {
            (if
              {(send $_recv :blank?) (send (send $_recv :present?) :!)}
              $!begin
              _recv
            )
            (if
              {(send $_recv :present?) (send (send $_recv :blank?) :!)}
              _recv
              $!begin
            )
          }
        PATTERN

        def_node_matcher :redundant_receiver_and_chain, <<~PATTERN
          {
            (if
              {(send $_recv :blank?) (send (send $_recv :present?) :!)}
              {nil? nil_type?}
              $(send _recv ...)
            )
            (if
              {(send $_recv :present?) (send (send $_recv :blank?) :!)}
              $(send _recv ...)
              {nil? nil_type?}
            )
          }
        PATTERN

        def on_if(node)
          return if ignore_if_node?(node)

          redundant_receiver_and_other(node) do |receiver, other|
            return if ignore_other_node?(other) || receiver.nil?

            register_offense(node, receiver, other)
          end

          redundant_receiver_and_chain(node) do |receiver, chain|
            return if ignore_chain_node?(chain) || receiver.nil?

            register_chain_offense(node, receiver, chain)
          end
        end

        private

        def register_offense(node, receiver, other)
          replacement = replacement(node, receiver, other)
          add_offense(node, message: message(node, replacement)) do |corrector|
            corrector.replace(node, replacement)
          end
        end

        def register_chain_offense(node, receiver, chain)
          replacement = chain_replacement(receiver, chain)
          add_offense(node, message: message(node, replacement)) do |corrector|
            corrector.replace(node, replacement)
          end
        end

        def ignore_if_node?(node)
          node.elsif? || heredoc_body?(node)
        end

        # The replacement only has the opening `<<~TEXT` of a heredoc, not its body.
        def heredoc_body?(node)
          node.each_descendant(:any_str).any? do |string|
            string.heredoc? && node.source_range.contains?(string.loc.heredoc_end)
          end
        end

        def ignore_other_node?(node)
          node&.type?(:if, :rescue, :while)
        end

        def ignore_chain_node?(node)
          node.assignment? || node.operator_method?
        end

        def message(node, replacement)
          prefer  = replacement.gsub(/^\s*|\n/, '')
          current = current(node).gsub(/^\s*|\n/, '')
          format(MSG, prefer: prefer, current: current)
        end

        def current(node)
          if !node.ternary? && node.source.include?("\n")
            "#{node.loc.keyword.with(end_pos: node.condition.loc.selector.end_pos).source} ... end"
          else
            node.source.gsub(/\n\s*/, ' ')
          end
        end

        def replacement(node, receiver, other)
          or_source = other.nil? || other.nil_type? ? '' : " || #{build_source_for_or(other)}"

          replaced = "#{receiver.source}.presence#{or_source}"
          require_parentheses?(node, or_source) ? "(#{replaced})" : replaced
        end

        def require_parentheses?(node, or_source)
          return false if or_source.empty? || !(parent = node.parent)
          return !parent.parenthesized? || parent.receiver.equal?(node) if parent.call_type?

          parent.and_type?
        end

        def build_source_for_or(other)
          source = require_argument_parentheses?(other) ? build_source_with_arguments(other) : other.source

          operand?(source) ? source : "(#{source})"
        end

        def require_argument_parentheses?(other)
          return false if !other.call_type? || !other.arguments? || other.parenthesized? || other.assignment?

          !other.operator_method? || other.loc?(:dot)
        end

        def build_source_with_arguments(other)
          "#{method_range(other).source}(#{other.arguments.map(&:source).join(', ')})"
        end

        # Whether `source` can be an operand of `||` without parentheses, unlike e.g. `b and c`.
        def operand?(source)
          body = parse("def m; a || #{source} || b; end").ast&.body
          body&.or_type? && body.lhs.source == "a || #{source}"
        end

        def method_range(node)
          range_between(node.source_range.begin_pos, node.loc.selector.end_pos)
        end

        def chain_replacement(receiver, chain)
          replaced = "#{receiver.source}.presence&.#{chain.method_name}"
          replaced += "(#{chain.arguments.map(&:source).join(', ')})" if chain.arguments?
          replaced
        end
      end
    end
  end
end
