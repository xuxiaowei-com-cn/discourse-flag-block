# frozen_string_literal: true

# name: discourse-flag-block
# about: Per-user blocking of posts, topics and users with a personal activity-page list and JSON API.
# version: 0.1.0
# authors: 徐晓伟
# url: https://cnb.cool/xuxiaowei.com.cn/discourse-flag-block
# required_version: 3.2.0

enabled_site_setting :flag_block_enabled

register_asset "stylesheets/common/flag-block.scss"

module ::DiscourseFlagBlock
  PLUGIN_NAME = "discourse-flag-block"
end

require_relative "lib/discourse_flag_block/engine"

after_initialize do
  require_relative "lib/discourse_flag_block/visibility"
  require_relative "lib/discourse_flag_block/blocker"
  require_relative "lib/discourse_flag_block/guardian_extension"
  require_relative "lib/discourse_flag_block/topic_query_extension"
  require_relative "lib/discourse_flag_block/search_extension"
  require_relative "lib/discourse_flag_block/user_action_extension"
  require_relative "lib/discourse_flag_block/nested_replies_extension"

  reloadable_patch do
    ::Guardian.prepend(DiscourseFlagBlock::GuardianExtension)
    ::TopicQuery.prepend(DiscourseFlagBlock::TopicQueryExtension)
    ::Search.prepend(DiscourseFlagBlock::SearchExtension)
    ::UserAction.singleton_class.prepend(DiscourseFlagBlock::UserActionExtension)

    if defined?(::NestedReplies::TreeLoader)
      ::NestedReplies::TreeLoader.prepend(DiscourseFlagBlock::NestedRepliesExtension)
    end
  end

  # Standard topic streams live outside Guardian's scope-based checks in some
  # cases, so apply the same rule to every @filtered_posts relation.
  ::TopicView.apply_custom_default_scope do |scope, topic_view|
    DiscourseFlagBlock::Visibility.new(topic_view.guardian.user).filter_posts(scope)
  end

  add_to_serializer(:user_card, :flag_block_blocked_by_current_user) do
    DiscourseFlagBlock::Visibility.new(scope&.user).blocked_user?(object.id)
  end

  add_to_serializer(:user, :flag_block_blocked_by_current_user) do
    DiscourseFlagBlock::Visibility.new(scope&.user).blocked_user?(object.id)
  end

  # Restricted profiles use HiddenProfileSerializer (a BasicUserSerializer
  # subclass), so expose the current viewer's block state there as well.
  add_to_serializer(:hidden_profile, :flag_block_blocked_by_current_user) do
    DiscourseFlagBlock::Visibility.new(scope&.user).blocked_user?(object.id)
  end

  add_user_api_key_scope(
    :read_blocks,
    [
      {
        methods: :get,
        actions: %w[
          discourse_flag_block/api/v1/blocks#index
        ],
        formats: :json,
      },
    ],
  )

  add_user_api_key_scope(
    :manage_blocks,
    [
      {
        methods: %i[post delete],
        actions: %w[
          discourse_flag_block/api/v1/blocks#create
          discourse_flag_block/api/v1/blocks#destroy
        ],
        formats: :json,
      },
    ],
  )
end
