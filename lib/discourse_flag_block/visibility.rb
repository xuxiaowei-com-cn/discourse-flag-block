# frozen_string_literal: true

module ::DiscourseFlagBlock
  # Central, per-viewer visibility policy. Staff are deliberately excluded so
  # moderation and review views keep their full context.
  class Visibility
    attr_reader :user

    def initialize(user)
      @user = user
    end

    def active?
      SiteSetting.flag_block_enabled && user.present? && !user.staff?
    end

    def blocked_user_ids
      @blocked_user_ids ||=
        if active?
          BlockedUser.where(user_id: user.id).pluck(:blocked_user_id).to_set
        else
          Set.new
        end
    end

    def blocked_topic_ids
      @blocked_topic_ids ||=
        if active?
          BlockedTopic.where(user_id: user.id).pluck(:topic_id).to_set
        else
          Set.new
        end
    end

    def blocked_post_ids
      @blocked_post_ids ||=
        if active?
          BlockedPost.where(user_id: user.id).pluck(:post_id).to_set
        else
          Set.new
        end
    end

    def blocked_user?(user_id)
      blocked_user_ids.include?(user_id)
    end

    def blocked_topic?(topic)
      return false if !active? || !topic || topic.private_message?

      blocked_topic_ids.include?(topic.id) || blocked_user_ids.include?(topic.user_id)
    end

    def blocked_post?(post)
      return false if !active? || !post
      return false if post.topic&.private_message?

      blocked_post_ids.include?(post.id) || blocked_topic_ids.include?(post.topic_id) ||
        blocked_user_ids.include?(post.user_id)
    end

    # Adds the viewer's blocked-topic and blocked-author rules to a topics
    # relation. Private messages are intentionally outside the feature.
    def filter_topics(scope, table: "topics")
      return scope unless active?

      scope.where(
        <<~SQL,
          (#{table}.archetype = :flag_block_private_message OR (
            NOT EXISTS (
              SELECT 1
              FROM discourse_flag_block_blocked_topics flag_block_bt
              WHERE flag_block_bt.user_id = :flag_block_user_id
                AND flag_block_bt.topic_id = #{table}.id
            )
            AND NOT EXISTS (
              SELECT 1
              FROM discourse_flag_block_blocked_users flag_block_bu
              WHERE flag_block_bu.user_id = :flag_block_user_id
                AND flag_block_bu.blocked_user_id = #{table}.user_id
            )
          ))
        SQL
        flag_block_user_id: user.id,
        flag_block_private_message: Archetype.private_message,
      )
    end

    # Adds blocked-post, blocked-topic and blocked-author rules to a posts
    # relation. It safely works for a relation that only has the posts table.
    def filter_posts(scope, table: "posts")
      return scope unless active?

      scope.where(
        <<~SQL,
          (
            EXISTS (
              SELECT 1
              FROM topics flag_block_t
              WHERE flag_block_t.id = #{table}.topic_id
                AND flag_block_t.archetype = :flag_block_private_message
            )
            OR (
              NOT EXISTS (
                SELECT 1
                FROM discourse_flag_block_blocked_posts flag_block_bp
                WHERE flag_block_bp.user_id = :flag_block_user_id
                  AND flag_block_bp.post_id = #{table}.id
              )
              AND NOT EXISTS (
                SELECT 1
                FROM discourse_flag_block_blocked_users flag_block_bu
                WHERE flag_block_bu.user_id = :flag_block_user_id
                  AND flag_block_bu.blocked_user_id = #{table}.user_id
              )
              AND NOT EXISTS (
                SELECT 1
                FROM discourse_flag_block_blocked_topics flag_block_bt
                WHERE flag_block_bt.user_id = :flag_block_user_id
                  AND flag_block_bt.topic_id = #{table}.topic_id
              )
            )
          )
        SQL
        flag_block_user_id: user.id,
        flag_block_private_message: Archetype.private_message,
      )
    end

    # UserAction builds SQL with DB.build rather than ActiveRecord relations.
    # `t`, `p` and `a` are the aliases for topic, post and user_action.
    def filter_user_action_builder(builder)
      return builder unless active?

      builder.where(
        <<~SQL,
          (
            t.archetype = :flag_block_private_message
            OR (
              NOT EXISTS (
                SELECT 1
                FROM discourse_flag_block_blocked_topics flag_block_bt
                WHERE flag_block_bt.user_id = :flag_block_user_id
                  AND flag_block_bt.topic_id = t.id
              )
              AND NOT EXISTS (
                SELECT 1
                FROM discourse_flag_block_blocked_posts flag_block_bp
                WHERE flag_block_bp.user_id = :flag_block_user_id
                  AND flag_block_bp.post_id = p.id
              )
              AND NOT EXISTS (
                SELECT 1
                FROM discourse_flag_block_blocked_users flag_block_bu
                WHERE flag_block_bu.user_id = :flag_block_user_id
                  AND flag_block_bu.blocked_user_id = COALESCE(p.user_id, t.user_id)
              )
            )
          )
        SQL
        flag_block_user_id: user.id,
        flag_block_private_message: Archetype.private_message,
      )
    end
  end
end
