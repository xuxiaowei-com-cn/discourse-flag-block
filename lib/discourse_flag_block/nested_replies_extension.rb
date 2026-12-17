# frozen_string_literal: true

module ::DiscourseFlagBlock
  module NestedRepliesExtension
    def apply_visibility(scope, posts_table: "posts")
      result = super
      ::DiscourseFlagBlock::Visibility.new(guardian.user).filter_posts(
        result,
        table: posts_table,
      )
    end
  end
end
