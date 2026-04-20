# frozen_string_literal: true

module Api
  module Merchant
    class CustomFieldsController < BaseController
      # GET /api/merchant/custom_fields
      def show
        render_success(data: { custom_fields: current_merchant.custom_fields })
      end

      # PUT /api/merchant/custom_fields
      def update
        if current_merchant.update(custom_fields: custom_fields_params)
          render_success(
            data: { custom_fields: current_merchant.custom_fields },
            message: '自定义字段更新成功'
          )
        else
          render_error(
            message: '更新失败',
            errors: current_merchant.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      private

      def custom_fields_params
        return [] unless params[:custom_fields].present?

        params[:custom_fields].map do |field|
          {
            'name' => field[:name].to_s,
            'type' => (field[:type] || 'text').to_s,
            'required' => field[:required] == true || field[:required] == 'true',
            'options' => Array(field[:options]).map(&:to_s).reject(&:blank?)
          }
        end
      end
    end
  end
end
