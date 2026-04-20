# frozen_string_literal: true

module Api
  module Merchant
    class ProductsController < BaseController
      before_action :set_product, only: [:show, :update, :destroy, :submit_review, :withdraw_review, :unpublish]

      # GET /api/merchant/products
      def index
        @products = Product.by_merchant(current_merchant.id)

        # 搜索（使用分词）
        if params[:keyword].present?
          @products = search_products(@products, params[:keyword])
        end

        # 状态筛选
        @products = @products.where(status: params[:status]) if params[:status].present?

        # 分类筛选
        if params[:category_path].present?
          @products = @products.by_category_prefix(params[:category_path])
        end

        # 标签筛选
        @products = @products.with_tag(params[:tag]) if params[:tag].present?

        # 排序
        @products = @products.ordered

        # 分页
        @products = @products.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/merchant/products/:id
      def show
      end

      # POST /api/merchant/products
      def create
        @product = Product.new(product_params)
        @product.merchant_id = current_merchant.id
        @product.status = 'draft'

        if @product.save
          handle_distribution_rule(@product)
          render :show, status: :created
        else
          render_error(
            message: 'Create product failed',
            errors: @product.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # PATCH/PUT /api/merchant/products/:id
      def update
        # 修改商品后回退到草稿状态
        update_data = product_params.to_h.merge(status: 'draft', reject_reason: nil)
        if @product.update(update_data)
          handle_distribution_rule(@product)
          render :show
        else
          render_error(
            message: 'Update product failed',
            errors: @product.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # DELETE /api/merchant/products/:id
      def destroy
        @product.destroy
        render_success(message: 'Product deleted successfully')
      end

      # POST /api/merchant/products/:id/submit_review
      def submit_review
        if @product.banned?
          render_error(
            message: 'Cannot submit review',
            error: 'This product has been banned',
            status: :forbidden
          )
          return
        end

        # 可信任管理员直接通过审核
        if current_merchant_user.trusted?
          @product.publish!
        else
          @product.submit_review!
        end
        render :show
      end

      # POST /api/merchant/products/:id/withdraw_review
      def withdraw_review
        unless @product.pending_review?
          render_error(
            message: 'Cannot withdraw',
            error: 'Product is not in review',
            status: :unprocessable_content
          )
          return
        end

        @product.withdraw_review!
        render :show
      end

      # POST /api/merchant/products/:id/unpublish
      def unpublish
        unless @product.active?
          render_error(
            message: 'Cannot unpublish',
            error: 'Product is not active',
            status: :unprocessable_content
          )
          return
        end

        @product.unpublish!
        render :show
      end

      private

      def set_product
        @product = Product.by_merchant(current_merchant.id).find(params[:id])
      rescue Mongoid::Errors::DocumentNotFound
        render_error(
          message: 'Not found',
          error: 'Product not found',
          status: :not_found
        )
      end

      def product_params
        permitted = params.require(:product).permit(
          :name, :title, :description, :category_path, :sort_order, :status,
          tags: [], images: [],
          spec_options: [:name, values: []],
          skus: [:id, :price, :original_price, :stock, :image, :is_default, :promotion_price, :promotion_start, :promotion_end, :promotion_tag, specs: {}]
        )

        # 处理自定义字段值（动态key，需要单独处理）
        if params[:product][:custom_field_values].present?
          permitted[:custom_field_values] = params[:product][:custom_field_values].to_unsafe_h
        end

        # 处理物流规则（动态key，需要单独处理）
        if params[:product][:shipping_rule].present?
          permitted[:shipping_rule] = params[:product][:shipping_rule].to_unsafe_h
        end

        permitted
      end

      # 分词搜索商品
      # 优先使用分词索引，如果分词服务不可用则降级到正则搜索
      def search_products(products, keyword)
        tokens = TokenizerService.tokenize(keyword)

        if tokens.present?
          # 使用分词索引查询（$all = 必须包含所有词）
          products.where(:search_tokens.all => tokens)
        else
          # 降级：分词失败时使用正则匹配
          keyword_regex = /#{Regexp.escape(keyword)}/i
          products.where(:$or => [
            { name: keyword_regex },
            { title: keyword_regex }
          ])
        end
      end

      def handle_distribution_rule(product)
        rule_params = params.dig(:product, :distribution_rule)
        return unless rule_params.present?

        if rule_params[:enabled]
          rule = DistributionRule.find_or_initialize_by(target_type: 'Product', target_id: product.id.to_s)
          rule.assign_attributes(
            enabled: true,
            commission_type: rule_params[:commission_type],
            commission_value: rule_params[:commission_value],
            start_at: rule_params[:start_at].presence,
            end_at: rule_params[:end_at].presence
          )
          rule.save!
        else
          # 禁用分销规则
          DistributionRule.where(target_type: 'Product', target_id: product.id.to_s).update_all(enabled: false)
        end
      end
    end
  end
end
