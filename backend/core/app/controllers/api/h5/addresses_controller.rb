# frozen_string_literal: true

module Api
  module H5
    class AddressesController < BaseController
      # GET /api/h5/addresses
      def index
        @addresses = current_user.addresses.order(created_at: :desc)

        render 'api/h5/addresses/index'
      end

      # GET /api/h5/addresses/:id
      def show
        @address = current_user.addresses.find(params[:id])

        render 'api/h5/addresses/show'
      end

      # POST /api/h5/addresses
      def create
        @address = current_user.addresses.build(address_params)

        if @address.save
          render 'api/h5/addresses/show', status: :created
        else
          render json: { success: false, message: '创建失败', errors: @address.errors.full_messages }, status: :unprocessable_content
        end
      end

      # PUT /api/h5/addresses/:id
      def update
        @address = current_user.addresses.find(params[:id])

        if @address.update(address_params)
          render 'api/h5/addresses/show'
        else
          render json: { success: false, message: '更新失败', errors: @address.errors.full_messages }, status: :unprocessable_content
        end
      end

      # DELETE /api/h5/addresses/:id
      def destroy
        @address = current_user.addresses.find(params[:id])
        @address.destroy

        render json: { success: true, message: '删除成功' }
      end

      # PUT /api/h5/addresses/:id/set_default
      def set_default
        @address = current_user.addresses.find(params[:id])
        @address.update!(is_default: true)

        render json: { success: true, message: '设置成功' }
      end

      private

      def address_params
        permitted = params.require(:address).permit(:name, :phone, :province, :city, :district, :detail, :address, :postal_code, :is_default)
        # 兼容前端使用 detail 字段
        if permitted[:detail].present? && permitted[:address].blank?
          permitted[:address] = permitted.delete(:detail)
        end
        permitted
      end
    end
  end
end
