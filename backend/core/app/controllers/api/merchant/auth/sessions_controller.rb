# frozen_string_literal: true

module Api
  module Merchant
    module Auth
      class SessionsController < DeviseTokenAuth::SessionsController
        include ApiErrorHandler

        # Skip CSRF protection for API requests
        skip_before_action :verify_authenticity_token

        before_action :set_default_format

        private

        def set_default_format
          request.format = :json unless params[:format]
        end

        protected

        def render_create_success
          # 验证是否有有效商户
          unless @resource.has_active_merchant?
            render_error(
              message: 'Login failed',
              error: 'No active merchant associated with your account',
              status: :forbidden
            )
            return
          end

          render 'api/merchant/auth/sessions/create', status: :ok
        end

        def render_create_error_bad_credentials
          if @account_disabled
            render_error(
              message: 'Login failed',
              error: 'Your account has been disabled',
              status: :unauthorized
            )
          else
            render_error(
              message: 'Login failed',
              error: 'Invalid email or password',
              status: :unauthorized
            )
          end
        end

        def render_create_error_account_locked
          render_error(
            message: 'Login failed',
            error: 'Your account has been locked',
            status: :unauthorized
          )
        end

        def render_destroy_success
          render_success(message: 'Logged out successfully')
        end

        def render_destroy_error
          render_error(
            message: 'Logout failed',
            error: 'Unable to logout',
            status: :not_found
          )
        end

        private

        # 重写登录验证，检查用户状态
        def valid_params?(key, val)
          resource = resource_class.find_by(email: val)
          return super unless resource

          if resource.status == 'inactive'
            @account_disabled = true
            return false
          end

          super
        end
      end
    end
  end
end
