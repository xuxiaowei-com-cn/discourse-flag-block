# frozen_string_literal: true

module ::DiscourseFlagBlock
  class BlockedPost < ::ActiveRecord::Base
    self.table_name = "discourse_flag_block_blocked_posts"

    belongs_to :user
    belongs_to :post

    validates :post_id, uniqueness: { scope: :user_id }
    validate :not_first_post

    private

    def not_first_post
      return if post_id.blank? || post.blank? || post.post_number != 1

      errors.add(:post_id, :invalid)
    end
  end
end

# == Schema Information
#
# Table name: discourse_flag_block_blocked_posts
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  post_id    :bigint           not null
#  user_id    :bigint           not null
#
# Indexes
#
#  idx_flag_block_posts_owner_target                    (user_id,post_id) UNIQUE
#  index_discourse_flag_block_blocked_posts_on_post_id  (post_id)
#
# Foreign Keys
#
#  fk_rails_...  (post_id => posts.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
