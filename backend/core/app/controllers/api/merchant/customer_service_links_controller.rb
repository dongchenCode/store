# frozen_string_literal: true

module Api
  module Merchant
    class CustomerServiceLinksController < BaseController
      before_action :set_customer_service_link, only: [:show, :update, :destroy]

      # GET /api/merchant/customer_service_links
      def index
        @links = current_merchant.customer_service_links.ordered

        # 状态筛选
        @links = @links.where(status: params[:status]) if params[:status].present?

        render :index
      end

      # GET /api/merchant/customer_service_links/:id
      def show
        render :show
      end

      # POST /api/merchant/customer_service_links
      def create
        @link = current_merchant.customer_service_links.build(link_params)

        # 设置默认位置
        if @link.position.blank?
          max_position = current_merchant.customer_service_links.maximum(:position) || 0
          @link.position = max_position + 1
        end

        if @link.save
          render :show, status: :created
        else
          render_validation_error(@link)
        end
      end

      # PATCH/PUT /api/merchant/customer_service_links/:id
      def update
        if @link.update(link_params)
          render :show
        else
          render_validation_error(@link)
        end
      end

      # DELETE /api/merchant/customer_service_links/:id
      def destroy
        @link.destroy!
        render_success(message: '删除成功')
      end

      # POST /api/merchant/customer_service_links/reorder
      # 重新排序
      def reorder
        ids = params[:ids]
        return render_error(message: '缺少 ids 参数', status: :bad_request) if ids.blank?

        ActiveRecord::Base.transaction do
          ids.each_with_index do |id, index|
            current_merchant.customer_service_links.where(id: id).update_all(position: index)
          end
        end

        render_success(message: '排序成功')
      end

      private

      def set_customer_service_link
        @link = current_merchant.customer_service_links.find(params[:id])
      end

      def link_params
        params.require(:customer_service_link).permit(:name, :url, :status, :position)
      end
    end
  end
end
