# frozen_string_literal: true

module ::DiscourseFlagBlock
  class BlockedTopic < ::ActiveRecord::Base
    self.table_name = "discourse_flag_block_blocked_topics"

    belongs_to :user
    belongs_to :topic

    validates :topic_id, uniqueness: { scope: :user_id }
  end
end
