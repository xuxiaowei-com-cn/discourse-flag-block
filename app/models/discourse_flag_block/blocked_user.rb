# frozen_string_literal: true

module ::DiscourseFlagBlock
  class BlockedUser < ::ActiveRecord::Base
    self.table_name = "discourse_flag_block_blocked_users"

    belongs_to :user
    belongs_to :blocked_user, class_name: "::User"

    validates :blocked_user_id, uniqueness: { scope: :user_id }
    validate :not_self

    private

    def not_self
      errors.add(:blocked_user_id, :invalid) if user_id.present? && user_id == blocked_user_id
    end
  end
end

# == Schema Information
#
# Table name: discourse_flag_block_blocked_users
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  blocked_user_id :bigint           not null
#  user_id         :bigint           not null
#
# Indexes
#
#  idx_flag_block_users_owner_target                            (user_id,blocked_user_id) UNIQUE
#  index_discourse_flag_block_blocked_users_on_blocked_user_id  (blocked_user_id)
#
# Foreign Keys
#
#  fk_rails_...  (blocked_user_id => users.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
