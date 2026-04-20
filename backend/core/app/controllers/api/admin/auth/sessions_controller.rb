# frozen_string_literal: true

module Api
  module Admin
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
          render 'api/admin/auth/sessions/create', status: :ok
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

        def render_error(message:, error: nil, errors: nil, status: :unprocessable_content)
          render 'api/shared/error', status: status, locals: {
            message: message,
            error: error,
            errors: errors
          }.compact
        end

        def render_success(message: nil, data: nil, status: :ok)
          render 'api/shared/success', status: status, locals: {
            message: message,
            data: data
          }.compact
        end
      end
    end
  end
end
