# frozen_string_literal: true

module Api
  module Admin
    class UsersController < BaseController
      before_action :set_user, only: [:show, :addresses]

      # GET /api/admin/users
      def index
        @users = User.all

        # 搜索
        if params[:keyword].present?
          keyword = "%#{params[:keyword]}%"
          @users = @users.where('name ILIKE ? OR email ILIKE ? OR phone ILIKE ?', keyword, keyword, keyword)
        end

        # 状态筛选
        @users = @users.where(status: params[:status]) if params[:status].present?

        # 分页
        @users = @users.order(created_at: :desc).page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/admin/users/index'
      end

      # GET /api/admin/users/:id
      def show
        render 'api/admin/users/show'
      end

      # GET /api/admin/users/:id/addresses
      def addresses
        @addresses = @user.addresses.default_first
        render 'api/admin/users/addresses'
      end

      private

      def set_user
        @user = User.find(params[:id])
      end
    end
  end
end
