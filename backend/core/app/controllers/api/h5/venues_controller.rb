# frozen_string_literal: true

module Api
  module H5
    class VenuesController < BaseController
      skip_before_action :authenticate_api_h5_user!
      before_action :set_user_by_token_if_present

      # GET /api/h5/venues
      def index
        section = params[:section] || 'home'
        @venues = current_merchant.venues.active.by_section(section).ordered.includes(:venue_products)

        render 'api/h5/venues/index'
      end

      # GET /api/h5/venues/:id
      def show
        @venue = current_merchant.venues.find_by!(venue_no: params[:id])

        unless @venue.active?
          return render json: { success: false, message: '会场不存在或已下架' }, status: :not_found
        end

        render 'api/h5/venues/show'
      end

      # GET /api/h5/venues/:id/products
      def products
        @venue = current_merchant.venues.find_by!(venue_no: params[:id])

        unless @venue.active?
          return render json: { success: false, message: '会场不存在或已下架' }, status: :not_found
        end

        # 获取会场商品 ID 列表
        product_ids = @venue.venue_products.order(sort_order: :asc).pluck(:product_id)

        # 查询商品并分页
        @products = Product.active.by_merchant(current_merchant.id)
                           .where(:id.in => product_ids)
                           .page(pagination_params[:page])
                           .per(pagination_params[:per_page])

        # 如果是分销商，获取分销规则
        @is_distributor = current_user&.is_distributor?
        @distribution_rules = @is_distributor ? load_distribution_rules(@products) : {}

        render 'api/h5/venues/products'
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
