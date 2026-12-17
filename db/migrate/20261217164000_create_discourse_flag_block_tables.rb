# frozen_string_literal: true

class CreateDiscourseFlagBlockTables < ActiveRecord::Migration[8.0]
  def change
    create_table :discourse_flag_block_blocked_users do |t|
      t.bigint :user_id, null: false
      t.bigint :blocked_user_id, null: false
      t.timestamps
    end

    add_index :discourse_flag_block_blocked_users,
              %i[user_id blocked_user_id],
              unique: true,
              name: "idx_flag_block_users_owner_target"
    add_index :discourse_flag_block_blocked_users, :blocked_user_id
    add_foreign_key :discourse_flag_block_blocked_users, :users, on_delete: :cascade
    add_foreign_key :discourse_flag_block_blocked_users,
                    :users,
                    column: :blocked_user_id,
                    on_delete: :cascade
    add_check_constraint :discourse_flag_block_blocked_users,
                         "user_id <> blocked_user_id",
                         name: "flag_block_users_not_self"

    create_table :discourse_flag_block_blocked_topics do |t|
      t.bigint :user_id, null: false
      t.bigint :topic_id, null: false
      t.timestamps
    end

    add_index :discourse_flag_block_blocked_topics,
              %i[user_id topic_id],
              unique: true,
              name: "idx_flag_block_topics_owner_target"
    add_index :discourse_flag_block_blocked_topics, :topic_id
    add_foreign_key :discourse_flag_block_blocked_topics, :users, on_delete: :cascade
    add_foreign_key :discourse_flag_block_blocked_topics, :topics, on_delete: :cascade

    create_table :discourse_flag_block_blocked_posts do |t|
      t.bigint :user_id, null: false
      t.bigint :post_id, null: false
      t.timestamps
    end

    add_index :discourse_flag_block_blocked_posts,
              %i[user_id post_id],
              unique: true,
              name: "idx_flag_block_posts_owner_target"
    add_index :discourse_flag_block_blocked_posts, :post_id
    add_foreign_key :discourse_flag_block_blocked_posts, :users, on_delete: :cascade
    add_foreign_key :discourse_flag_block_blocked_posts, :posts, on_delete: :cascade
  end
end
