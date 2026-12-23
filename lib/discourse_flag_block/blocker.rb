# frozen_string_literal: true

module ::DiscourseFlagBlock
  class Blocker
    Result = Struct.new(:block_type, :target_id, :user_blocked, keyword_init: true)

    def initialize(viewer)
      @viewer = viewer
    end

    def block(kind, target_id)
      ensure_can_use!
      id = normalize_id!(target_id)

      case kind.to_s
      when "users"
        block_user!(find_user!(id))
      when "topics"
        block_topic!(find_topic!(id))
      when "posts"
        block_post!(find_post!(id))
      else
        raise Discourse::NotFound
      end
    end

    def unblock(kind, target_id)
      ensure_can_use!
      id = normalize_id!(target_id)

      case kind.to_s
      when "users"
        BlockedUser.where(user_id: @viewer.id, blocked_user_id: id).delete_all
      when "topics"
        BlockedTopic.where(user_id: @viewer.id, topic_id: id).delete_all
      when "posts"
        BlockedPost.where(user_id: @viewer.id, post_id: id).delete_all
      else
        raise Discourse::NotFound
      end
    end

    private

    def ensure_can_use!
      if !SiteSetting.flag_block_enabled || @viewer.blank? || @viewer.staff? ||
           @viewer.anonymous?
        raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.staff_not_supported"))
      end
    end

    def normalize_id!(value)
      id = Integer(value.to_s, 10)
      raise Discourse::InvalidParameters.new(:id) unless id.positive?

      id
    rescue ArgumentError
      raise Discourse::InvalidParameters.new(:id)
    end

    def find_user!(id)
      User.find_by(id: id) || raise(Discourse::NotFound)
    end

    def find_topic!(id)
      Topic.find_by(id: id) || raise(Discourse::NotFound)
    end

    def find_post!(id)
      Post.find_by(id: id) || raise(Discourse::NotFound)
    end

    def visibility
      @visibility ||= Visibility.new(@viewer)
    end

    def block_user!(target_user)
      if target_user.id == @viewer.id
        raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.self_block"))
      end
      if target_user.id == Discourse::SYSTEM_USER_ID
        raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.self_block"))
      end

      find_or_create_rule!(BlockedUser, user_id: @viewer.id, blocked_user_id: target_user.id)
      Result.new(block_type: "user", target_id: target_user.id, user_blocked: true)
    end

    def block_topic!(topic)
      if topic.user_id == @viewer.id
        raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.self_block"))
      end
      if topic.private_message?
        raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.private_message"))
      end

      ensure_visible_topic!(topic)

      find_or_create_rule!(BlockedTopic, user_id: @viewer.id, topic_id: topic.id)
      Result.new(
        block_type: "topic",
        target_id: topic.id,
        user_blocked: cascade_user_block!(topic.user_id),
      )
    end

    def block_post!(post)
      if post.user_id == @viewer.id
        raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.self_block"))
      end
      if post.topic.private_message?
        raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.private_message"))
      end

      ensure_visible_post!(post)

      # The first post is the topic. Store the normalized rule only, so there
      # can never be a separate post entry and topic entry for the same action.
      return block_topic!(post.topic) if post.post_number == 1

      find_or_create_rule!(BlockedPost, user_id: @viewer.id, post_id: post.id)
      Result.new(
        block_type: "post",
        target_id: post.id,
        user_blocked: cascade_user_block!(post.user_id),
      )
    end

    def cascade_user_block!(blocked_user_id)
      return false unless SiteSetting.flag_block_block_user_when_blocking_content

      find_or_create_rule!(BlockedUser, user_id: @viewer.id, blocked_user_id: blocked_user_id)
      true
    end

    # The models validate uniqueness before insert, so create_or_find_by! raises
    # RecordInvalid instead of falling back to the existing row. Find first to
    # keep POST /blocked_*.json idempotent, and recover from a concurrent insert
    # hitting the unique index.
    def find_or_create_rule!(klass, attributes)
      klass.find_by(attributes) || klass.create!(attributes)
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid => e
      klass.find_by(attributes) || raise(e)
    end

    def ensure_visible_topic!(topic)
      return if Guardian.new(@viewer).can_see_topic?(topic) || visibility.blocked_topic?(topic) ||
        viewer_acted_on_post?(topic.first_post)

      raise Discourse::NotFound
    end

    def ensure_visible_post!(post)
      return if Guardian.new(@viewer).can_see_post?(post) || visibility.blocked_post?(post) ||
        viewer_acted_on_post?(post)

      raise Discourse::NotFound
    end

    # 当前用户在这层楼上做过动作（最常见的是举报后帖子被论坛自动隐藏）。
    # 举报本身可能让帖子对举报人不可见，但用户已经明确举报过它，随后拉黑应被允许。
    def viewer_acted_on_post?(post)
      post.present? && PostAction.exists?(user_id: @viewer.id, post_id: post.id)
    end
  end
end
