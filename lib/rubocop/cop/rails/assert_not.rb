# frozen_string_literal: true

module RuboCop
  module Cop
    module Rails
      # Use `assert_not` instead of `assert !`.
      #
      # @example
      #   # bad
      #   assert !x
      #
      #   # good
      #   assert_not x
      #
      class AssertNot < Base
        include RangeHelp
        extend AutoCorrector

        MSG = 'Prefer `assert_not` over `assert !`.'
        RESTRICT_ON_SEND = %i[assert].freeze

        # @!method negated_argument(node)
        def_node_matcher :negated_argument, '(send nil? :assert $(send _ :!) ...)'

        def on_send(node)
          negation = negated_argument(node)
          return unless negation&.prefix_bang? && !negation.loc.dot

          add_offense(node) do |corrector|
            autocorrect(corrector, node, negation) if safe_to_remove_negation?(node, negation)
          end
        end

        private

        def safe_to_remove_negation?(node, negation)
          return true if node.parenthesized?

          !negation.receiver.hash_type? && negation.loc.selector.line == negation.receiver.first_line
        end

        def autocorrect(corrector, node, negation)
          bang = negation.loc.selector
          same_line = node.loc.selector.line == bang.line
          range = range_with_surrounding_space(bang, side: same_line ? :both : :right, newlines: false)
          spacing = same_line && !node.parenthesized? ? ' ' : ''

          corrector.replace(node.loc.selector, 'assert_not')
          corrector.replace(range, spacing)
        end
      end
    end
  end
end
