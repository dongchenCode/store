import api from './index'

export default {
  // 登录（短信验证码，自动注册）
  login(phone: string, verification_code: string) {
    return api.post('/auth/sign_in', {
      phone,
      verification_code
    })
  },

  // 发送验证码（需要图形验证码）
  sendVerificationCode(phone: string, captchaValidate?: string) {
    return api.post('/verification_codes/send', { 
      phone, 
      captcha_validate: captchaValidate
    })
  },

  // 登出
  logout() {
    return api.delete('/auth/sign_out')
  }
}
