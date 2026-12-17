# frozen_string_literal: true

module ::DiscourseFlagBlock
  class BlockedTopic < ::ActiveRecord::Base
    self.table_name = "discourse_flag_block_blocked_topics"

    belongs_to :user
    belongs_to :topic

    validates :topic_id, uniqueness: { scope: :user_id }
  end
end

# == Schema Information
#
# Table name: discourse_flag_block_blocked_topics
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  topic_id   :bigint           not null
#  user_id    :bigint           not null
#
# Indexes
#
#  idx_flag_block_topics_owner_target                     (user_id,topic_id) UNIQUE
#  index_discourse_flag_block_blocked_topics_on_topic_id  (topic_id)
#
# Foreign Keys
#
#  fk_rails_...  (topic_id => topics.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
