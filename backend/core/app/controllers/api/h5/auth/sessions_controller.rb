# frozen_string_literal: true

module Api
  module H5
    module Auth
      class SessionsController < DeviseTokenAuth::SessionsController
        include ApiErrorHandler

        # Skip CSRF protection for API requests
        skip_before_action :verify_authenticity_token

        before_action :set_default_format

        # 重写 create 方法支持短信验证码登录（自动注册）
        def create
          phone = params[:phone]
          verification_code = params[:verification_code]

          return render_create_error_bad_credentials if phone.blank? || verification_code.blank?

          # 验证短信验证码
          unless VerificationCodeService.verify_code?(phone, 'login', verification_code)
            return render_error(
              message: '登录失败',
              error: '验证码错误或已过期',
              status: :unauthorized
            )
          end

          # 通过手机号查找用户，不存在则自动创建
          @resource = User.find_by(uid: phone)

          unless @resource
            # 自动创建用户
            random_password = SecureRandom.random_number(10**6).to_s.rjust(6, '0')
            @resource = User.new(
              phone: phone,
              email: "#{phone}@phone.com",
              password: random_password,
              password_confirmation: random_password,
              name: "用户#{phone[-4..]}",
              provider: 'phone',
              uid: phone
            )

            unless @resource.save
              return render_error(
                message: '登录失败',
                error: @resource.errors.full_messages.first || '创建用户失败',
                status: :unprocessable_content
              )
            end
          end

          unless @resource.active?
            return render_create_error_account_locked
          end

          # 生成 token
          @token = @resource.create_token
          @resource.save!

          sign_in(:user, @resource, store: false, bypass: false)

          render_create_success
        end

        private

        def set_default_format
          request.format = :json unless params[:format]
        end

        protected

        def render_create_success
          render 'api/h5/auth/sessions/create', status: :ok
        end

        def render_create_error_bad_credentials
          render_error(
            message: '登录失败',
            error: '手机号或验证码不能为空',
            status: :unauthorized
          )
        end

        def render_create_error_account_locked
          render_error(
            message: '登录失败',
            error: '账号已被禁用',
            status: :unauthorized
          )
        end

        def render_create_error_not_confirmed
          render_error(
            message: '登录失败',
            error: '账号未激活',
            status: :unauthorized
          )
        end

        def render_destroy_success
          render_success(message: '退出成功')
        end

        def render_destroy_error
          render_error(
            message: '退出失败',
            error: '用户未登录',
            status: :not_found
          )
        end
      end
    end
  end
end
