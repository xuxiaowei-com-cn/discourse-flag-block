# frozen_string_literal: true

module ::DiscourseFlagBlock
  module Api
    module V1
      class BlocksController < ::ApplicationController
        requires_plugin "discourse-flag-block"
        requires_login

        DEFAULT_PER_PAGE = 20
        MAX_PER_PAGE = 100
        KINDS = {
          "users" => {
            model: "DiscourseFlagBlock::BlockedUser",
            include: :blocked_user,
            serializer: "DiscourseFlagBlock::BlockedUserSerializer",
            response_key: "blocked_users",
          },
          "topics" => {
            model: "DiscourseFlagBlock::BlockedTopic",
            include: { topic: :user },
            serializer: "DiscourseFlagBlock::BlockedTopicSerializer",
            response_key: "blocked_topics",
          },
          "posts" => {
            model: "DiscourseFlagBlock::BlockedPost",
            include: { post: %i[user topic] },
            serializer: "DiscourseFlagBlock::BlockedPostSerializer",
            response_key: "blocked_posts",
          },
        }.freeze

        before_action :ensure_regular_user
        before_action :set_kind

        def index
          config = kind_config
          page = positive_integer(params[:page], default: 1)
          per_page = positive_integer(params[:per_page], default: DEFAULT_PER_PAGE)
          per_page = per_page.clamp(1, MAX_PER_PAGE)

          scope = relation(config).where(user_id: current_user.id)
          total = scope.count
          records =
            scope
              .includes(config[:include])
              .order(created_at: :desc, id: :desc)
              .offset((page - 1) * per_page)
              .limit(per_page)

          items =
            records.map do |record|
              serializer_class(config).new(record, scope: guardian, root: false).as_json
            end

          render json: {
                   config[:response_key] => items,
                   meta: {
                     page: page,
                     per_page: per_page,
                     total: total,
                     total_pages: (total.to_f / per_page).ceil,
                     has_more: page * per_page < total,
                   },
                 }
        end

        def create
          target_id =
            begin
              Integer(params.require(:target_id).to_s, 10)
            rescue ArgumentError
              raise Discourse::InvalidParameters.new(:target_id)
            end

          result = Blocker.new(current_user).block(params[:kind], target_id)
          render json: {
                   block: {
                     type: result.block_type,
                     target_id: result.target_id,
                     user_blocked: result.user_blocked,
                   },
                 }
        end

        def destroy
          target_id =
            begin
              Integer(params[:id].to_s, 10)
            rescue ArgumentError
              raise Discourse::InvalidParameters.new(:id)
            end

          Blocker.new(current_user).unblock(params[:kind], target_id)
          render json: { success: "OK" }
        end

        private

        def ensure_regular_user
          return if current_user.present? && !current_user.staff?

          raise Discourse::InvalidAccess.new(I18n.t("flag_block.errors.staff_not_supported"))
        end

        def set_kind
          @kind = params[:kind].to_s
          raise Discourse::NotFound unless KINDS.key?(@kind)
        end

        def kind_config
          KINDS.fetch(@kind)
        end

        def relation(config)
          config[:model].constantize.all
        end

        def serializer_class(config)
          config[:serializer].constantize
        end

        def positive_integer(value, default:)
          parsed = Integer(value.to_s, 10)
          parsed.positive? ? parsed : default
        rescue ArgumentError
          default
        end
      end
    end
  end
end
