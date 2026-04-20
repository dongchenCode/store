# frozen_string_literal: true

module Api
  module Merchant
    class VenuesController < BaseController
      before_action :set_venue, only: [:show, :update, :destroy, :add_products, :remove_product, :reorder_products, :products]

      # GET /api/merchant/venues
      def index
        @venues = current_merchant.venues

        # 板块筛选
        @venues = @venues.by_section(params[:section]) if params[:section].present?

        # 状态筛选
        @venues = @venues.where(status: params[:status]) if params[:status].present?

        # 搜索
        if params[:q].present?
          @venues = @venues.where('name ILIKE ? OR title ILIKE ?', "%#{params[:q]}%", "%#{params[:q]}%")
        end

        # 分页
        @venues = @venues.ordered.page(pagination_params[:page]).per(pagination_params[:per_page])

        render :index
      end

      # GET /api/merchant/venues/:id
      def show
        render :show
      end

      # POST /api/merchant/venues
      def create
        @venue = current_merchant.venues.build(venue_params)

        if @venue.save
          handle_distribution_rule(@venue)
          render :show, status: :created
        else
          render_validation_error(@venue)
        end
      end

      # PATCH/PUT /api/merchant/venues/:id
      def update
        if @venue.update(venue_params)
          handle_distribution_rule(@venue)
          render :show
        else
          render_validation_error(@venue)
        end
      end

      # DELETE /api/merchant/venues/:id
      def destroy
        @venue.destroy!
        render_success(message: '会场已删除')
      end

      # POST /api/merchant/venues/:id/add_products
      # 添加商品到会场（只能添加本商户的商品）
      def add_products
        product_ids = params[:product_ids] || []

        # 验证商品属于当前商户
        valid_products = Product.active.by_merchant(current_merchant.id).where(:id.in => product_ids)
        valid_ids = valid_products.pluck(:id).map(&:to_s)

        added_count = 0
        valid_ids.each do |product_id|
          @venue.add_product(product_id)
          added_count += 1
        rescue ActiveRecord::RecordInvalid
          # 商品已存在，跳过
        end

        skipped_count = product_ids.size - valid_ids.size
        message = "已添加 #{added_count} 个商品"
        message += "，#{skipped_count} 个商品不属于当前商户已跳过" if skipped_count > 0

        render_success(message: message)
      end

      # DELETE /api/merchant/venues/:id/remove_product
      # 从会场移除商品
      def remove_product
        product_id = params[:product_id]

        if product_id.blank?
          return render_error(message: '缺少商品ID', status: :unprocessable_content)
        end

        @venue.remove_product(product_id)
        render_success(message: '商品已移除')
      end

      # POST /api/merchant/venues/:id/reorder_products
      # 重新排序商品
      def reorder_products
        product_ids = params[:product_ids] || []
        @venue.set_products(product_ids)
        render_success(message: '商品顺序已更新')
      end

      # GET /api/merchant/venues/sections
      # 获取所有板块选项
      def sections
        sections = Venue::SECTIONS.map { |key, name| { value: key, label: name } }
        render_success(data: { sections: sections })
      end

      # GET /api/merchant/venues/:id/products
      # 获取会场关联的商品列表
      def products
        venue_products = @venue.venue_products.ordered
        product_ids = venue_products.pluck(:product_id)

        # 从 MongoDB 获取商品信息（只取当前商户的商品）
        products_hash = Product.by_merchant(current_merchant.id).where(:id.in => product_ids).index_by { |p| p.id.to_s }

        @products = product_ids.map do |id|
          product = products_hash[id]
          next nil unless product

          {
            id: product.id.to_s,
            name: product.name,
            title: product.title,
            price: product.price,
            stock: product.stock,
            status: product.status,
            images: product.images
          }
        end.compact

        render :products
      end

      private

      def set_venue
        @venue = current_merchant.venues.find_by!(venue_no: params[:id])
      end

      def venue_params
        params.require(:venue).permit(
          :name, :title, :description, :section, :status, :sort_order,
          :discount_type, :discount_threshold, :discount_value, :discount_enabled,
          :discount_start_at, :discount_end_at,
          :distribution_rule_priority,
          tags: [], cover_images: []
        )
      end

      def handle_distribution_rule(venue)
        rule_params = params.dig(:venue, :distribution_rule)
        return unless rule_params.present?

        if rule_params[:enabled]
          rule = venue.distribution_rule || venue.build_distribution_rule(target_type: 'Venue', target_id: venue.venue_no)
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
          venue.distribution_rule&.update!(enabled: false)
        end
      end
    end
  end
end
