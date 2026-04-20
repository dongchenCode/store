# frozen_string_literal: true

module Api
  module H5
    class VerificationCodesController < BaseController
      skip_before_action :authenticate_api_h5_user!

      # POST /api/h5/verification_codes/send
      # 发送短信验证码
      def send_code
        phone = params[:phone]
        scene = params[:scene] || 'register'
        captcha_validate = params[:captcha_validate]

        if phone.blank?
          return render_error(message: '请输入手机号')
        end

        unless phone.match?(/\A1[3-9]\d{9}\z/)
          return render_error(message: '手机号格式不正确')
        end

        # 校验图形验证码
        if captcha_validate.blank?
          return render_error(message: '请完成图形验证')
        end

        unless verify_captcha(captcha_validate, phone)
          return render_error(message: '图形验证失败，请重试')
        end

        # 发送验证码（统一使用 login 场景）
        VerificationCodeService.verification_code!(phone, 'login')

        render_success(message: '验证码已发送')
      end

      private

      # 校验易盾图形验证码
      def verify_captcha(validate, user_info)
        return true if Rails.env.test? # 测试环境跳过

        begin
          result = YidunService.new.verify(
            validate: validate,
            user: user_info
          )
          result['result'] == true
        rescue => e
          Rails.logger.error "Yidun captcha verify error: #{e.message}"
          false
        end
      end
    end
  end
end
