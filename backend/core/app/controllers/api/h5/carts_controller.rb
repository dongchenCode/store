# frozen_string_literal: true

module Api
  module H5
    class CartsController < BaseController
      before_action :set_cart_item, only: [:update, :destroy]

      # GET /api/h5/cart
      # 获取购物车列表（只返回 source=cart 的商品，不包含立即购买的临时记录）
      def show
        @cart_items = current_user_cart_items.cart
        render 'api/h5/carts/index'
      end

      # POST /api/h5/cart/items
      # 添加商品到购物车
      def create
        # 验证商品和 SKU 是否存在
        product = Product.by_merchant(current_merchant.id).find(cart_params[:product_id])
        sku = product.find_sku(cart_params[:sku_id])
        unless sku
          return render_error(message: '规格不存在', error: 'SKU not found')
        end

        if cart_params[:source] == 'buy_now'
          # 立即购买：清除旧的 buy_now 记录，创建新记录
          current_user_cart_items.buy_now.destroy_all
          if cart_params[:quantity].to_i > sku['stock'].to_i
            return render_error(message: '库存不足', error: 'Insufficient stock')
          end
          cart_item = current_user_cart_items.build(cart_params)
        else
          # 购物车：已存在则累加数量
          cart_item = current_user_cart_items.cart.find_by(product_id: cart_params[:product_id], sku_id: cart_params[:sku_id])

          if cart_item
            new_quantity = cart_item.quantity + cart_params[:quantity].to_i
            if new_quantity > sku['stock'].to_i
              return render_error(message: '库存不足', error: 'Insufficient stock')
            end
            cart_item.quantity = new_quantity
            cart_item.venue_no = cart_params[:venue_no] if cart_params[:venue_no].present?
          else
            if cart_params[:quantity].to_i > sku['stock'].to_i
              return render_error(message: '库存不足', error: 'Insufficient stock')
            end
            cart_item = current_user_cart_items.build(cart_params)
          end
        end

        if cart_item.save
          render_success(message: '添加成功', data: { id: cart_item.id, quantity: cart_item.quantity })
        else
          render_error(message: '添加失败', error: cart_item.errors.full_messages.first, errors: cart_item.errors.full_messages)
        end
      rescue Mongoid::Errors::DocumentNotFound
        render_error(message: '商品不存在或已下架', error: 'Product not found', status: :not_found)
      end

      # PATCH /api/h5/cart/items/:id
      # 更新购物车商品数量
      def update
        quantity = params[:quantity].to_i
        if quantity < 1
          return render_error(message: '数量不能小于1', error: 'Invalid quantity')
        end

        # 检查库存
        if @cart_item.sku && quantity > @cart_item.sku['stock'].to_i
          return render_error(message: '库存不足', error: 'Insufficient stock')
        end

        if @cart_item.update(quantity: quantity)
          render_success(message: '更新成功', data: { id: @cart_item.id, quantity: @cart_item.quantity })
        else
          render_error(message: '更新失败', error: @cart_item.errors.full_messages.first, errors: @cart_item.errors.full_messages)
        end
      end

      # DELETE /api/h5/cart/items/:id
      # 删除购物车商品
      def destroy
        @cart_item.destroy
        render_success(message: '删除成功')
      end

      # DELETE /api/h5/cart
      # 清空购物车（只清空 source=cart 的商品）
      def clear
        current_user_cart_items.cart.destroy_all
        render_success(message: '购物车已清空')
      end

      # POST /api/h5/cart/batch_destroy
      # 批量删除购物车商品
      def batch_destroy
        ids = params[:ids]
        if ids.blank?
          return render_error(message: '请选择要删除的商品', error: 'No items selected')
        end

        deleted_count = current_user_cart_items.where(id: ids).destroy_all.count
        render_success(message: "已删除 #{deleted_count} 件商品", data: { deleted_count: deleted_count })
      end

      private

      def current_user_cart_items
        CartItem.by_user(current_user.user_no).by_merchant(current_merchant.code)
      end

      def set_cart_item
        @cart_item = current_user_cart_items.find(params[:id])
      end

      def cart_params
        params.require(:cart_item).permit(:product_id, :sku_id, :quantity, :venue_no, :source).merge(merchant_code: current_merchant.code)
      end
    end
  end
end
