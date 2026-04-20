# frozen_string_literal: true

module Api
  module Admin
    class ProductsController < BaseController
      before_action :set_product, only: [:show, :approve, :reject, :ban, :unban]

      # GET /api/admin/products
      # 商品市场 - 查看所有商户上架的商品和待审核的商品
      def index
        # 状态筛选
        if params[:status].present?
          case params[:status]
          when 'pending_review'
            @products = Product.where(status: 'pending_review')
          when 'active'
            @products = Product.active
          when 'banned'
            @products = Product.where(status: 'banned')
          else
            @products = Product.where(:status.in => ['active', 'pending_review'])
          end
        else
          # 默认显示已上架和待审核的商品
          @products = Product.where(:status.in => ['active', 'pending_review'])
        end

        # 搜索（使用分词）
        if params[:keyword].present?
          @products = search_products(@products, params[:keyword])
        end

        # 商户筛选
        @products = @products.by_merchant(params[:merchant_id].to_i) if params[:merchant_id].present?

        # 分类筛选
        if params[:category_path].present?
          @products = @products.by_category_prefix(params[:category_path])
        end

        # 标签筛选
        @products = @products.with_tag(params[:tag]) if params[:tag].present?

        # 排序（放在分页前）
        @products = @products.ordered

        # 分页
        @products = @products.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/admin/products/:id
      def show
      end

      # POST /api/admin/products/:id/approve
      def approve
        unless @product.pending_review?
          render_error(
            message: 'Cannot approve',
            error: 'Product is not pending review',
            status: :unprocessable_content
          )
          return
        end

        @product.publish!
        render :show
      end

      # POST /api/admin/products/:id/reject
      def reject
        unless @product.pending_review?
          render_error(
            message: 'Cannot reject',
            error: 'Product is not pending review',
            status: :unprocessable_content
          )
          return
        end

        reject_reason = params[:reject_reason].to_s.strip
        if reject_reason.blank?
          render_error(
            message: 'Reject reason required',
            error: 'Please provide a reason for rejection',
            status: :unprocessable_content
          )
          return
        end

        @product.update!(status: 'draft', reject_reason: reject_reason)
        render :show
      end

      # POST /api/admin/products/:id/ban
      def ban
        @product.ban!
        render :show
      end

      # POST /api/admin/products/:id/unban
      def unban
        @product.unban!
        render :show
      end

      private

      def set_product
        @product = Product.find(params[:id])
      rescue Mongoid::Errors::DocumentNotFound
        render_error(
          message: 'Not found',
          error: 'Product not found',
          status: :not_found
        )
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
    end
  end
end
