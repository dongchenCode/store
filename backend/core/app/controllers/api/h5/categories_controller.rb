# frozen_string_literal: true

module Api
  module H5
    class CategoriesController < BaseController
      skip_before_action :authenticate_api_h5_user!
      before_action :set_user_by_token_if_present

      # GET /api/h5/categories
      def index
        # 获取所有一级分类
        @categories = Category.active.by_level(1).ordered

        render 'api/h5/categories/index'
      end

      # GET /api/h5/categories/:id
      def show
        @category = Category.find(params[:id])

        # 获取子分类
        @children = Category.active.children_of(@category.path).ordered

        render 'api/h5/categories/show'
      end

      # GET /api/h5/categories/:id/products
      def products
        @category = Category.find(params[:id])

        # 获取该分类下的商品（包括子分类）
        @products = Product.active.by_category_prefix(@category.path).ordered

        # 分页
        @products = @products.page(pagination_params[:page]).per(pagination_params[:per_page])

        # 如果是分销商，获取分销规则
        @is_distributor = current_user&.is_distributor?
        @distribution_rules = @is_distributor ? load_distribution_rules(@products) : {}

        render 'api/h5/categories/products'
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
