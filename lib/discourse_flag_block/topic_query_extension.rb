# frozen_string_literal: true

module ::DiscourseFlagBlock
  module TopicQueryExtension
    def default_results(options = {})
      result = super
      ::DiscourseFlagBlock::Visibility.new(@user).filter_topics(result)
    end
  end
end
