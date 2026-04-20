# frozen_string_literal: true

module Api
  module Merchant
    class MarketplaceController < BaseController
      before_action :set_product, only: [:show, :copy]

      # GET /api/merchant/marketplace
      # 获取商品市场列表（所有商户的上架商品）
      def index
        @products = Product.active

        # 排除当前商户自己的商品
        @products = @products.where(:merchant_id.ne => current_merchant.id) if params[:exclude_own] == 'true'

        # 搜索（使用分词）
        if params[:keyword].present?
          @products = search_products(@products, params[:keyword])
        end

        # 分类筛选
        if params[:category_path].present?
          @products = @products.by_category_prefix(params[:category_path])
        end

        # 标签筛选
        @products = @products.with_tag(params[:tag]) if params[:tag].present?

        # 价格区间
        @products = @products.where(:price.gte => params[:min_price].to_f) if params[:min_price].present?
        @products = @products.where(:price.lte => params[:max_price].to_f) if params[:max_price].present?

        # 商户筛选
        @products = @products.where(merchant_id: params[:merchant_id].to_i) if params[:merchant_id].present?

        # 排序
        sort = params[:sort] || 'newest'
        @products = case sort
                    when 'price_asc'
                      @products.price_asc
                    when 'price_desc'
                      @products.price_desc
                    when 'sales'
                      @products.order(sales_count: :desc)
                    else
                      @products.newest
                    end

        # 分页
        @products = @products.page(pagination_params[:page]).per(pagination_params[:per_page])

        # 预加载商户信息
        merchant_ids = @products.map(&:merchant_id).uniq
        @merchants = ::Merchant.where(id: merchant_ids).index_by(&:id)
      end

      # GET /api/merchant/marketplace/:id
      # 获取商品详情
      def show
        @merchant = @product.merchant
      end

      # POST /api/merchant/marketplace/:id/copy
      # 复制商品（卖同款）
      def copy
        @new_product = Product.new(
          merchant_id: current_merchant.id,
          name: @product.name,
          title: @product.title,
          description: @product.description,
          category_path: @product.category_path,
          tags: @product.tags.dup,
          images: @product.images.dup,
          spec_options: @product.spec_options.deep_dup,
          skus: @product.skus.deep_dup.map do |sku|
            # 清除 ID（让 before_save 回调自动生成新 ID）和库存
            sku.except('id').merge('stock' => 0)
          end,
          status: 'draft'  # 复制后为草稿状态
        )

        if @new_product.save
          render :copy, status: :created
        else
          render_error(
            message: 'Copy product failed',
            errors: @new_product.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      private

      def set_product
        @product = Product.active.find(params[:id])
      rescue Mongoid::Errors::DocumentNotFound
        render_error(message: 'Product not found', status: :not_found)
      end

      # 分词搜索商品
      def search_products(products, keyword)
        tokens = TokenizerService.tokenize(keyword)

        if tokens.present?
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
    end
  end
end
