# frozen_string_literal: true

module Api
  module Merchant
    class BannersController < BaseController
      before_action :set_banner, only: [:show, :update, :destroy, :toggle_status]

      # GET /api/merchant/banners
      def index
        @banners = current_merchant.banners.ordered

        # 按平台筛选
        if params[:platform].present?
          @banners = @banners.where(platform: params[:platform])
        end

        # 按状态筛选
        if params[:status].present?
          @banners = @banners.where(status: params[:status])
        end

        @banners = @banners.page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/merchant/banners/index'
      end

      # GET /api/merchant/banners/:id
      def show
        render 'api/merchant/banners/show'
      end

      # POST /api/merchant/banners
      def create
        @banner = current_merchant.banners.build(banner_params)

        if @banner.save
          render 'api/merchant/banners/show', status: :created
        else
          render_error(
            message: '创建失败',
            error: @banner.errors.full_messages.first,
            errors: @banner.errors.full_messages
          )
        end
      end

      # PATCH /api/merchant/banners/:id
      def update
        if @banner.update(banner_params)
          render 'api/merchant/banners/show'
        else
          render_error(
            message: '更新失败',
            error: @banner.errors.full_messages.first,
            errors: @banner.errors.full_messages
          )
        end
      end

      # DELETE /api/merchant/banners/:id
      def destroy
        @banner.destroy
        render_success(message: '删除成功')
      end

      # POST /api/merchant/banners/:id/toggle_status
      def toggle_status
        new_status = @banner.active? ? :inactive : :active
        if @banner.update(status: new_status)
          render 'api/merchant/banners/show'
        else
          render_error(message: '操作失败', error: @banner.errors.full_messages.first)
        end
      end

      private

      def set_banner
        @banner = current_merchant.banners.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render_error(message: '轮播图不存在', error: 'Banner not found', status: :not_found)
      end

      def banner_params
        params.require(:banner).permit(
          :title,
          :image_url,
          :link_url,
          :platform,
          :sort_order,
          :status,
          :start_at,
          :end_at
        )
      end
    end
  end
end
