# frozen_string_literal: true

module ::DiscourseFlagBlock
  module SearchExtension
    def posts_query(limit, type_filter: nil, aggregate_search: false)
      result = super
      ::DiscourseFlagBlock::Visibility.new(@guardian.user).filter_posts(result)
    end
  end
end
