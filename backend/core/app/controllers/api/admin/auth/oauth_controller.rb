# frozen_string_literal: true

module Api
  module Admin
    module Auth
      class OauthController < BaseController
        include DeviseTokenAuth::Concerns::SetUserByToken
        include ApiErrorHandler

        skip_before_action :authenticate_api_admin_admin_user!, only: [:authorize, :callback]

        # POST /api/admin/auth/oauth/:provider
        # 发起 OAuth2 授权请求，返回授权 URL
        def authorize
          result = oauth_service.generate_authorize_url
          @authorize_url = result[:authorize_url]
          @state = result[:state]
          render 'api/admin/auth/oauth/authorize', status: :ok
        rescue Oauth2ClientService::ConfigurationError => e
          render_error(message: 'OAuth not configured', error: e.message, status: :unprocessable_entity)
        end

        # GET/POST /api/admin/auth/oauth/:provider/callback
        # 处理 OAuth2 回调，用 authorization code 换取用户信息并登录
        def callback
          validate_callback_params!
          oauth_service.verify_state!(params[:state])

          result = oauth_service.authenticate(params[:code])
          admin_user = oauth_service.find_admin_user(result[:user_info])

          validate_admin_user!(admin_user)

          # 保存 gearbox tokens 到 admin_user
          oauth_service.save_tokens!(admin_user, result[:token_data])

          sign_in_admin_user!(admin_user)

          @resource = admin_user
          render 'api/admin/auth/oauth/callback', status: :ok
        rescue Oauth2ClientService::ConfigurationError => e
          render_error(message: 'OAuth not configured', error: e.message, status: :unprocessable_entity)
        rescue Oauth2ClientService::InvalidStateError => e
          render_error(message: 'Invalid or expired state', error: e.message, status: :bad_request)
        rescue Oauth2ClientService::TokenExchangeError, Oauth2ClientService::UserInfoError => e
          log_oauth_error(e)
          render_error(message: 'OAuth authentication failed', error: e.message, status: :unauthorized)
        rescue StandardError => e
          log_oauth_error(e)
          render_error(message: 'OAuth authentication failed', error: e.message, status: :unauthorized)
        end

        private

        def oauth_service
          @oauth_service ||= Oauth2ClientService.new(params[:provider])
        end

        def validate_callback_params!
          return if params[:code].present?

          raise Oauth2ClientService::Error, 'Authorization code is required'
        end

        def validate_admin_user!(admin_user)
          raise Oauth2ClientService::Error, 'No admin user found for this OAuth account' if admin_user.nil?
          raise Oauth2ClientService::Error, 'Your account has been disabled' unless admin_user.active?
        end

        def sign_in_admin_user!(admin_user)
          # 生成 devise_token_auth 的认证 token
          token = admin_user.create_new_auth_token

          # 在响应头中设置 token
          response.headers.merge!(
            'access-token' => token['access-token'],
            'token-type' => token['token-type'],
            'client' => token['client'],
            'expiry' => token['expiry'],
            'uid' => token['uid']
          )

          # 更新登录信息
          admin_user.update(
            current_sign_in_at: Time.current,
            last_sign_in_at: admin_user.current_sign_in_at,
            current_sign_in_ip: request.remote_ip,
            last_sign_in_ip: admin_user.current_sign_in_ip,
            sign_in_count: (admin_user.sign_in_count || 0) + 1
          )
        end

        def log_oauth_error(error)
          Rails.logger.error "[OAuth] Error during #{params[:provider]} authentication: #{error.message}"
          Rails.logger.error error.backtrace&.first(10)&.join("\n")
        end
      end
    end
  end
end
