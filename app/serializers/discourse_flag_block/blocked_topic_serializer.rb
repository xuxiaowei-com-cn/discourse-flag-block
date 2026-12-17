# frozen_string_literal: true

module ::DiscourseFlagBlock
  class BlockedTopicSerializer < ::ApplicationSerializer
    attributes :topic_id,
               :title,
               :slug,
               :url,
               :author_id,
               :author_username,
               :category_id,
               :blocked_at

    def topic_id
      object.topic_id
    end

    def title
      object.topic.title
    end

    def slug
      object.topic.slug
    end

    def url
      object.topic.relative_url
    end

    def author_id
      object.topic.user_id
    end

    def author_username
      object.topic.user&.username
    end

    def category_id
      object.topic.category_id
    end

    def blocked_at
      object.created_at.iso8601(3)
    end
  end
end
