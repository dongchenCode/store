# frozen_string_literal: true

module Api
  module Open
    class BaseController < Api::BaseController
      # 必须包含基本的请求参数
      before_action :verify_basic_parameters
      before_action :verify_action_signature

      class << self
        # 声明每个 action 需要验证签名的参数
        # 用法: sign_with index: [:category_path, :page, :per_page]
        def sign_with(action_keys_mapping)
          @action_sign_keys ||= {}
          @action_sign_keys.merge!(action_keys_mapping.transform_keys(&:to_sym))
        end

        def action_sign_keys
          @action_sign_keys ||= {}
        end
      end

      private

      def current_merchant
        @merchant
      end

      def verify_basic_parameters
        merchant_code = params[:merchant_code]
        signature = params[:signature]
        sign_timestamp = params[:sign_timestamp]
        sign_nonce = params[:sign_nonce]
        sign_type = params[:sign_type]

        # 验证必填的签名参数
        if [merchant_code, signature, sign_timestamp, sign_nonce, sign_type].any?(&:blank?)
          return render_error(message: '缺少签名参数', status: :bad_request)
        end

        # 验证签名类型
        unless sign_type == 'HMAC-SHA256'
          return render_error(message: '不支持的签名类型', status: :bad_request)
        end

        # 查找商户
        @merchant = ::Merchant.active.find_by(code: merchant_code)
        unless @merchant
          return render_error(message: '无效的商户', status: :unauthorized)
        end
      end

      def verify_action_signature
        action_keys = self.class.action_sign_keys[action_name.to_sym] || []
        sign_keys = %w[merchant_code sign_type sign_timestamp sign_nonce] + action_keys.map(&:to_s)

        # 构建签名参数 Hash
        sign_params = sign_keys.each_with_object({}) do |key, hash|
          next if params[key].to_s.empty?

          hash[key] = params[key].to_s
        end

        # 使用 SignatureService 验证签名
        unless SignatureService.verify_signature(sign_params, @merchant.secret_key, sign_params.keys.sort, params[:signature])
          render_error(message: '签名验证失败', status: :unauthorized)
        end
      end
    end
  end
end
