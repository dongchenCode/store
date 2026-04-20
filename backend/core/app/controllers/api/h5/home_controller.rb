# frozen_string_literal: true

module Api
  module H5
    class HomeController < BaseController
      skip_before_action :authenticate_api_h5_user!
      before_action :set_user_by_token_if_present

      # GET /api/h5/home
      def index
        # 获取首页轮播图（从配置或 Banner 表获取，这里简化处理）
        @banners = []

        # 获取商户的商品列表（分页）
        @products = Product.active.by_merchant(current_merchant.id).ordered

        # 按分类筛选
        if params[:category_path].present?
          @products = @products.by_category_prefix(params[:category_path])
        end

        @products = @products.page(pagination_params[:page]).per(pagination_params[:per_page])

        # 如果是分销商，获取分销规则
        @is_distributor = current_user&.is_distributor?
        @distribution_rules = @is_distributor ? load_distribution_rules(@products) : {}

        render 'api/h5/home/index'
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
