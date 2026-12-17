# frozen_string_literal: true

module ::DiscourseFlagBlock
  class BlockedUserSerializer < ::ApplicationSerializer
    attributes :user_id,
               :username,
               :name,
               :avatar_template,
               :profile_url,
               :blocked_at

    def user_id
      object.blocked_user_id
    end

    def username
      object.blocked_user.username
    end

    def name
      object.blocked_user.name
    end

    def avatar_template
      object.blocked_user.avatar_template
    end

    def profile_url
      "/u/#{object.blocked_user.username_lower}"
    end

    def blocked_at
      object.created_at.iso8601(3)
    end
  end
end
