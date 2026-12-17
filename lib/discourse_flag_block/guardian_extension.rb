# frozen_string_literal: true

module ::DiscourseFlagBlock
  module GuardianExtension
    def flag_block_visibility
      @flag_block_visibility ||= ::DiscourseFlagBlock::Visibility.new(@user)
    end

    def can_see_topic?(topic, *args)
      return false unless super

      !flag_block_visibility.blocked_topic?(topic)
    end

    def can_see_post?(post)
      return false unless super

      !flag_block_visibility.blocked_post?(post)
    end

    def visible_topic_scope(scope, *args, **kwargs)
      flag_block_visibility.filter_topics(super)
    end

    def filter_visible_posts_without_topic_check(scope)
      flag_block_visibility.filter_posts(super)
    end
  end
end
