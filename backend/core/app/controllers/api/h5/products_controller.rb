# frozen_string_literal: true

module Api
  module H5
    class ProductsController < BaseController
      skip_before_action :authenticate_api_h5_user!
      before_action :set_user_by_token_if_present

      # GET /api/h5/products
      def index
        @products = Product.active.by_merchant(current_merchant.id).ordered

        # 分类筛选
        if params[:category_id].present?
          category = Category.find(params[:category_id])
          @products = @products.by_category_prefix(category.path) if category
        end

        # 关键词搜索
        if params[:keyword].present?
          keyword = params[:keyword].strip
          # 使用分词搜索，用 any_of 确保不破坏之前的过滤条件
          @products = @products.any_of(
            { :search_tokens.in => [keyword] },
            { name: /#{Regexp.escape(keyword)}/i },
            { title: /#{Regexp.escape(keyword)}/i }
          )
        end

        # 分页
        @products = @products.page(pagination_params[:page]).per(pagination_params[:per_page])

        # 如果是分销商，获取分销规则
        @is_distributor = current_user&.is_distributor?
        @distribution_rules = @is_distributor ? load_distribution_rules(@products) : {}

        render 'api/h5/products/index'
      end

      # GET /api/h5/products/:id
      def show
        @product = Product.by_merchant(current_merchant.id).find(params[:id])

        # 检查商品状态
        unless @product.active?
          return render json: { success: false, message: '商品不存在或已下架' }, status: :not_found
        end

        # 如果是分销商，获取分销规则
        @is_distributor = current_user&.is_distributor?
        @distribution_rule = @is_distributor ? DistributionRule.for_product(@product.id.to_s).active.first : nil

        render 'api/h5/products/show'
      rescue Mongoid::Errors::DocumentNotFound
        render json: { success: false, message: '商品不存在或已下架' }, status: :not_found
      end

      private

      def load_distribution_rules(products)
        product_ids = products.map { |p| p.id.to_s }
        rules = DistributionRule.for_product(product_ids).active.to_a
        rules.index_by { |r| r.target_id }
      end
    end
  end
end
