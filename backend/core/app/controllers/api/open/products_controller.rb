# frozen_string_literal: true

module Api
  module Open
    class ProductsController < BaseController
      # 声明 index action 需要验证签名的参数
      sign_with index: [:category_path, :page, :per_page]

      # POST /api/open/products
      def index
        @products = Product.active.by_merchant(@merchant.id).ordered

        # 按分类筛选
        if params[:category_path].present?
          @products = @products.by_category_prefix(params[:category_path])
        end

        @products = @products.page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/open/products/index'
      end
    end
  end
end
