# frozen_string_literal: true

module ::DiscourseFlagBlock
  class BlockedPostSerializer < ::ApplicationSerializer
    attributes :post_id,
               :topic_id,
               :topic_title,
               :post_number,
               :excerpt,
               :url,
               :author_id,
               :author_username,
               :blocked_at

    def post_id
      object.post_id
    end

    def topic_id
      object.post.topic_id
    end

    def topic_title
      # A blocked post can outlive a hard-deleted topic. Keep the list usable
      # (the client falls back to showing the topic id) instead of failing the
      # whole response when this association is gone.
      object.post.topic&.title || ""
    end

    def post_number
      object.post.post_number
    end

    def excerpt
      object.post.excerpt(200)
    end

    def url
      object.post.url
    end

    def author_id
      object.post.user_id
    end

    def author_username
      object.post.user&.username
    end

    def blocked_at
      object.created_at.iso8601(3)
    end
  end
end
