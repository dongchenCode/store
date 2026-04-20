# frozen_string_literal: true

module Api
  module Merchant
    class CategoriesController < BaseController
      # GET /api/merchant/categories
      # 获取分类列表（只读，供商品选择使用）
      # 参数：
      #   tree: 是否返回树形结构（默认 false）
      #   keyword: 搜索关键词
      #   level: 层级筛选
      def index
        @categories = Category.active.ordered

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

        # 树形结构
        @tree_mode = params[:tree] == 'true' || params[:tree] == '1'
        @category_tree = Category.build_tree(@categories.to_a) if @tree_mode
      end
    end
  end
end
