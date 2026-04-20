# frozen_string_literal: true

module Api
  module Admin
    class CategoriesController < BaseController
      before_action :set_category, only: [:show, :update, :destroy]

      # GET /api/admin/categories
      def index
        @categories = Category.ordered

        # 搜索
        if params[:keyword].present?
          keyword_regex = /#{Regexp.escape(params[:keyword])}/i
          @categories = @categories.where(:$or => [
            { name: keyword_regex },
            { path: keyword_regex }
          ])
        end

        # 层级筛选
        @categories = @categories.by_level(params[:level].to_i) if params[:level].present?

        # 状态筛选
        @categories = @categories.active if params[:active_only] == 'true'

        # 父分类筛选
        @categories = Category.children_of(params[:parent_path]).ordered if params[:parent_path].present?
      end

      # GET /api/admin/categories/:id
      def show
      end

      # POST /api/admin/categories
      def create
        path = category_params[:path]&.strip

        if path.blank?
          render_error(
            message: 'Create category failed',
            error: 'Category path is required',
            status: :unprocessable_content
          )
          return
        end

        # 使用 find_or_create_by_path 自动创建所有父分类
        @category = Category.find_or_create_by_path(path)

        unless @category
          render_error(
            message: 'Create category failed',
            error: 'Failed to create category',
            status: :unprocessable_content
          )
          return
        end

        # 更新其他属性（排除 path，因为已经设置）
        if @category.update(category_params.except(:path))
          render :show, status: :created
        else
          render_error(
            message: 'Create category failed',
            errors: @category.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # PATCH/PUT /api/admin/categories/:id
      def update
        if @category.update(category_params)
          render :show
        else
          render_error(
            message: 'Update category failed',
            errors: @category.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # DELETE /api/admin/categories/:id
      def destroy
        # 检查是否有子分类
        if @category.children.exists?
          render_error(
            message: 'Cannot delete category',
            error: 'This category has child categories. Please delete them first.',
            status: :unprocessable_content
          )
          return
        end

        # 检查是否有商品
        if @category.products_count.positive?
          render_error(
            message: 'Cannot delete category',
            error: "This category has #{@category.products_count} products. Please move or delete them first.",
            status: :unprocessable_content
          )
          return
        end

        @category.destroy
        render_success(message: 'Category deleted successfully')
      end

      # GET /api/admin/categories/tree
      def tree
        @roots = Category.roots.active
      end

      private

      def set_category
        @category = Category.find(params[:id])
      rescue Mongoid::Errors::DocumentNotFound
        render_error(
          message: 'Not found',
          error: 'Category not found',
          status: :not_found
        )
      end

      def category_params
        params.require(:category).permit(:name, :path, :sort_order, :status, :icon, :description)
      end
    end
  end
end
