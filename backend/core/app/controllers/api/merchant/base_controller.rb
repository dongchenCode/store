# frozen_string_literal: true

module Api
  module Merchant
    class BaseController < Api::BaseController
      include DeviseTokenAuth::Concerns::SetUserByToken

      before_action :authenticate_api_merchant_merchant_user!
      before_action :verify_active_merchant!

      private

      def current_merchant_user
        current_api_merchant_merchant_user
      end

      # 获取当前操作的商户
      def current_merchant
        @current_merchant ||= begin
          merchant_code = request.headers['X-Merchant-Code'] || session[:current_merchant_code]
          if merchant_code.present?
            current_merchant_user.merchants.active.find_by(code: merchant_code)
          else
            current_merchant_user.primary_merchant || current_merchant_user.active_merchants.first
          end
        end
      end

      # 验证是否有有效商户
      def verify_active_merchant!
        return if current_merchant_user.has_active_merchant?

        render_error(
          message: 'No active merchant',
          error: 'You do not have any active merchant associated with your account',
          status: :forbidden
        )
      end
    end
  end
end
