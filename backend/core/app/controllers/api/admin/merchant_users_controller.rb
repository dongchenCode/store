# frozen_string_literal: true

module Api
  module Admin
    class MerchantUsersController < BaseController
      before_action :set_merchant_user, only: [:show, :update, :destroy, :toggle_status, :remove_merchant, :set_primary_merchant]

      # GET /api/admin/merchant_users
      def index
        @merchant_users = MerchantUser.includes(:merchants).order(created_at: :desc)

        # 搜索
        if params[:keyword].present?
          @merchant_users = @merchant_users.where(
            'name ILIKE :keyword OR email ILIKE :keyword OR phone ILIKE :keyword',
            keyword: "%#{params[:keyword]}%"
          )
        end

        # 状态筛选
        @merchant_users = @merchant_users.where(status: params[:status]) if params[:status].present?

        # 商户筛选
        if params[:merchant_id].present?
          @merchant_users = @merchant_users.joins(:merchant_user_merchants)
                                           .where(merchant_user_merchants: { merchant_id: params[:merchant_id] })
        end

        # 分页
        @merchant_users = @merchant_users.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/admin/merchant_users/:id
      def show
      end

      # POST /api/admin/merchant_users
      def create
        @merchant_user = MerchantUser.new(merchant_user_params)
        @merchant_user.password = params[:merchant_user][:password] || SecureRandom.hex(8)

        ActiveRecord::Base.transaction do
          @merchant_user.save!

          # 关联商户
          if params[:merchant_ids].present?
            params[:merchant_ids].each_with_index do |merchant_id, index|
              @merchant_user.merchant_user_merchants.create!(
                merchant_id: merchant_id,
                is_primary: index.zero?
              )
            end
          end
        end

        render :show, status: :created
      rescue ActiveRecord::RecordInvalid
        render_error(
          message: 'Create merchant user failed',
          errors: @merchant_user.errors.full_messages,
          status: :unprocessable_content
        )
      end

      # PATCH/PUT /api/admin/merchant_users/:id
      def update
        ActiveRecord::Base.transaction do
          @merchant_user.update!(merchant_user_params)

          # 更新密码
          if params[:merchant_user][:password].present?
            @merchant_user.update!(password: params[:merchant_user][:password])
          end

          # 更新关联商户
          if params.key?(:merchant_ids)
            @merchant_user.merchant_user_merchants.destroy_all
            params[:merchant_ids].each_with_index do |merchant_id, index|
              @merchant_user.merchant_user_merchants.create!(
                merchant_id: merchant_id,
                is_primary: index.zero?
              )
            end
          end
        end

        render :show
      rescue ActiveRecord::RecordInvalid
        render_error(
          message: 'Update merchant user failed',
          errors: @merchant_user.errors.full_messages,
          status: :unprocessable_content
        )
      end

      # DELETE /api/admin/merchant_users/:id
      def destroy
        @merchant_user.destroy
        render_success(message: 'Merchant user deleted successfully')
      end

      # POST /api/admin/merchant_users/:id/toggle_status
      def toggle_status
        new_status = @merchant_user.active? ? :inactive : :active

        if @merchant_user.update(status: new_status)
          render :show
        else
          render_error(
            message: 'Toggle status failed',
            errors: @merchant_user.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # DELETE /api/admin/merchant_users/:id/merchants/:merchant_id
      def remove_merchant
        merchant_user_merchant = @merchant_user.merchant_user_merchants.find_by(merchant_id: params[:merchant_id])

        if merchant_user_merchant.nil?
          render_error(
            message: 'Remove merchant failed',
            error: 'Merchant association not found',
            status: :not_found
          )
          return
        end

        merchant_user_merchant.destroy
        render :show
      end

      # POST /api/admin/merchant_users/:id/merchants/:merchant_id/set_primary
      def set_primary_merchant
        merchant_user_merchant = @merchant_user.merchant_user_merchants.find_by(merchant_id: params[:merchant_id])

        if merchant_user_merchant.nil?
          render_error(
            message: 'Set primary merchant failed',
            error: 'Merchant association not found',
            status: :not_found
          )
          return
        end

        merchant_user_merchant.update!(is_primary: true)
        render :show
      end

      private

      def set_merchant_user
        @merchant_user = MerchantUser.find(params[:id])
      end

      def merchant_user_params
        params.require(:merchant_user).permit(:name, :email, :phone, :avatar, :status, :trusted)
      end
    end
  end
end
