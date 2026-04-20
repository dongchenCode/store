# frozen_string_literal: true

module Api
  module H5
    module Auth
      class EmbedController < BaseController
        # generate_link 是商户后端调用，不需要用户认证
        skip_before_action :set_current_merchant, only: [:generate_link]
        skip_before_action :authenticate_api_h5_user!, only: [:generate_link, :exchange_token]

        before_action :verify_merchant_signature, only: [:generate_link]

        # POST /api/h5/auth/embed/generate_link
        # 商户后端调用此接口获取嵌入链接
        #
        # 请求参数：
        # - merchant_code: 商户代码
        # - user_name: 用户名称
        # - user_no: 商户用户唯一标识
        # - phone: 用户手机号
        # - redirect_path: 跳转路径（可选，默认首页）
        # - sign_type: 签名类型（HMAC-SHA256）
        # - sign_timestamp: 签名时间戳（秒）
        # - sign_nonce: 签名随机字符串
        # - signature: 签名
        #
        # 返回：
        # - embed_url: 嵌入链接
        # - expires_at: 链接过期时间
        def generate_link
          # 验证必填参数
          required_params = %i[merchant_code user_no phone]
          missing_params = required_params.select { |p| params[p].blank? }
          if missing_params.any?
            return render_error(message: "缺少必填参数: #{missing_params.join(', ')}", status: :bad_request)
          end

          # 验证手机号格式
          unless params[:phone] =~ /\A1[3-9]\d{9}\z/
            return render_error(message: '手机号格式不正确', status: :bad_request)
          end

          # 生成一次性 token
          embed_token = EmbedTokenService.generate(
            merchant_code: @merchant.code,
            user_no: params[:user_no],
            user_name: params[:user_name],
            phone: params[:phone]
          )

          # 构建嵌入链接
          redirect_path = params[:redirect_path].presence || '/'
          base_url = @merchant.h5_base_url
          @embed_url = "#{base_url}/embed?token=#{embed_token}&redirect=#{CGI.escape(redirect_path)}"
          @expires_at = 5.minutes.from_now

          render 'api/h5/auth/embed/generate_link'
        end

        # POST /api/h5/auth/embed/exchange_token
        # H5 页面调用此接口用 embed_token 换取登录凭证
        #
        # 请求参数：
        # - token: 嵌入 token
        # - merchant_code: 商户代码（通过 header X-Merchant-Code，由 set_current_merchant 过滤器处理）
        def exchange_token
          token = params[:token]

          if token.blank?
            return render_error(message: '缺少 token 参数', status: :bad_request)
          end

          # 验证并消费 token
          token_data = EmbedTokenService.consume(token)
          unless token_data
            return render_error(message: 'token 无效或已过期', status: :unauthorized)
          end

          # 验证商户匹配
          unless token_data[:merchant_code] == current_merchant.code
            return render_error(message: '商户不匹配', status: :unauthorized)
          end

          # 查找或创建用户
          user = find_or_create_user(token_data)
          unless user
            return render_error(message: '用户创建失败', status: :unprocessable_content)
          end

          # 生成 devise_token_auth 凭证
          @user = user
          auth_token = @user.create_token
          @user.save!

          # 设置认证响应头
          response.headers['access-token'] = auth_token.token
          response.headers['token-type'] = 'Bearer'
          response.headers['client'] = auth_token.client
          response.headers['uid'] = @user.uid
          response.headers['expiry'] = auth_token.expiry.to_s

          render 'api/h5/auth/embed/exchange_token'
        end

        private

        # 嵌入接口签名的字段顺序
        EMBED_SIGN_ORDER = %w[merchant_code user_no phone sign_type sign_timestamp sign_nonce].freeze

        # 验证商户签名
        def verify_merchant_signature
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

          # 验证商户是否配置了嵌入密钥
          unless @merchant.embed_enabled?
            return render_error(message: '商户未启用嵌入功能', status: :forbidden)
          end

          # 构建签名参数 Hash
          sign_params = EMBED_SIGN_ORDER.each_with_object({}) do |key, hash|
            hash[key] = params[key].to_s
          end

          # 使用 SignatureService 验证签名
          unless SignatureService.verify_signature(sign_params, @merchant.secret_key, EMBED_SIGN_ORDER, signature)
            return render_error(message: '签名验证失败', status: :unauthorized)
          end
        end

        # 查找或创建用户
        def find_or_create_user(token_data)
          phone = token_data[:phone]
          user_no = token_data[:user_no]
          user_name = token_data[:user_name]

          # 先按 user_no 查找（uid = user_no）
          user = User.find_by(uid: user_no)

          if not user
            # 创建新用户，uid 使用商户传入的 user_no
            random_password = SecureRandom.random_number(10**6).to_s.rjust(6, '0')
            user = User.new(
              phone: phone,
              email: "#{user_no}@embed.com",
              password: random_password,
              password_confirmation: random_password,
              name: user_name.presence || "用户#{phone[-4..]}",
              provider: 'embed',
              uid: user_no
            )
          end

          user.save ? user : nil
        end
      end
    end
  end
end
