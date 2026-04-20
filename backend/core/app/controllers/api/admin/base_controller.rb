# frozen_string_literal: true

module Api
  module Admin
    class BaseController < Api::BaseController
      include DeviseTokenAuth::Concerns::SetUserByToken

      before_action :authenticate_api_admin_admin_user!
      before_action :validate_gearbox_token!

      private

      def current_admin
        current_api_admin_admin_user
      end

      # 验证 gearbox token 是否有效，如果过期则尝试刷新
      def validate_gearbox_token!
        return unless current_admin&.provider == 'gearbox'
        return unless current_admin.gearbox_tokens.present?

        oauth_service = Oauth2ClientService.new('gearbox')

        # token 仍然有效，无需处理
        return if oauth_service.token_valid?(current_admin)

        # token 过期，尝试刷新
        begin
          oauth_service.refresh_access_token!(current_admin)
          Rails.logger.info "[OAuth] Refreshed gearbox token for admin_user #{current_admin.id}"
        rescue Oauth2ClientService::RefreshTokenError => e
          Rails.logger.warn "[OAuth] Token refresh failed for admin_user #{current_admin.id}: #{e.message}"
          # 刷新失败，清空 devise token 强制重新登录
          sign_out current_admin
          render_error(message: 'Session expired, please login again', error: 'gearbox_token_expired', status: :unauthorized)
        end
      end
    end
  end
end
