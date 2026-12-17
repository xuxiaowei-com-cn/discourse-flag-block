# frozen_string_literal: true

module ::DiscourseFlagBlock
  module UserActionExtension
    def apply_common_filters(builder, user_id, guardian, ignore_private_messages = false)
      super
      ::DiscourseFlagBlock::Visibility.new(guardian&.user).filter_user_action_builder(builder)
      builder
    end
  end
end
