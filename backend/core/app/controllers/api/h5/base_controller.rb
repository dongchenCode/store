# frozen_string_literal: true

module Api
  module H5
    class BaseController < Api::BaseController
      include DeviseTokenAuth::Concerns::SetUserByToken

      before_action :set_current_merchant
      before_action :authenticate_api_h5_user!

      private

      def current_user
        current_api_h5_user
      end

      # 获取客户端标识
      def app_key
        @app_key ||= request.headers['X-App-Key'].presence
      end

      # 根据 X-Merchant-Code 设置当前商户
      def set_current_merchant
        merchant_code = request.headers['X-Merchant-Code']
        if merchant_code.present?
          @current_merchant = ::Merchant.find_by(code: merchant_code)
        end

        # 如果没有找到商户，返回错误
        unless @current_merchant
          render_error(message: '无效的商户标识', status: :bad_request)
        end
      end

      def current_merchant
        @current_merchant
      end

      # 尝试设置用户（不强制要求登录，用于跳过认证但仍需识别用户的场景）
      def set_user_by_token_if_present
        return unless request.headers['access-token'].present?

        begin
          set_user_by_token(:api_h5_user)
        rescue => e
          Rails.logger.debug "Optional auth failed: #{e.message}"
        end
      end
    end
  end
end
