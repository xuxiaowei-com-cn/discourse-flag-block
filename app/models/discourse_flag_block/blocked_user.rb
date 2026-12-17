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
