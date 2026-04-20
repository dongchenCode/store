# frozen_string_literal: true

module Api
  module Admin
    class MerchantsController < BaseController
      before_action :set_merchant, only: [:show, :update, :destroy, :toggle_status, :add_admin]

      # GET /api/admin/merchants
      def index
        @merchants = ::Merchant.order(created_at: :desc)

        # 搜索
        if params[:keyword].present?
          @merchants = @merchants.where(
            'name ILIKE :keyword OR code ILIKE :keyword OR contact_name ILIKE :keyword',
            keyword: "%#{params[:keyword]}%"
          )
        end

        # 状态筛选
        @merchants = @merchants.where(status: params[:status]) if params[:status].present?

        # 分页
        @merchants = @merchants.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/admin/merchants/:id
      def show
      end

      # POST /api/admin/merchants
      def create
        @merchant = ::Merchant.new(merchant_params)

        if @merchant.save
          render :show, status: :created
        else
          render_error(
            message: 'Create merchant failed',
            errors: @merchant.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # PATCH/PUT /api/admin/merchants/:id
      def update
        if @merchant.update(merchant_params)
          render :show
        else
          render_error(
            message: 'Update merchant failed',
            errors: @merchant.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # DELETE /api/admin/merchants/:id
      def destroy
        @merchant.destroy
        render_success(message: 'Merchant deleted successfully')
      end

      # POST /api/admin/merchants/:id/toggle_status
      def toggle_status
        new_status = @merchant.active? ? :inactive : :active

        if @merchant.update(status: new_status)
          render :show
        else
          render_error(
            message: 'Toggle status failed',
            errors: @merchant.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # POST /api/admin/merchants/:id/add_admin
      def add_admin
        user_ids = params[:user_ids] || []

        if user_ids.empty?
          render_error(
            message: 'Add admin failed',
            error: 'No user IDs provided',
            status: :unprocessable_content
          )
          return
        end

        ActiveRecord::Base.transaction do
          user_ids.each do |user_id|
            # 跳过已存在的关联
            next if MerchantUserMerchant.exists?(merchant_user_id: user_id, merchant_id: @merchant.id)

            MerchantUserMerchant.create!(
              merchant_user_id: user_id,
              merchant_id: @merchant.id,
              is_primary: false
            )
          end
        end

        render :show
      rescue ActiveRecord::RecordInvalid => e
        render_error(
          message: 'Add admin failed',
          error: e.message,
          status: :unprocessable_content
        )
      end

      private

      def set_merchant
        @merchant = ::Merchant.find(params[:id])
      end

      def merchant_params
        params.require(:merchant).permit(
          :name, :contact_name, :contact_phone, :contact_email,
          :address, :description, :logo, :status
        )
      end
    end
  end
end
