import axios from 'axios'
import { showToast } from 'vant'
import { useAuthStore } from '@/stores/auth'
import router from '@/router'
import { isWechatMiniProgram, miniProgramReLaunch } from '@/utils/wechat'

const api = axios.create({
  baseURL: window.APP_CONFIG?.apiBaseUrl || '/api/h5',
  timeout: 30000,
  headers: {
    'Content-Type': 'application/json',
  },
})

// 请求拦截器
api.interceptors.request.use(
  (config) => {
    const authStore = useAuthStore()
    
    // 添加商户标识头
    const merchantCode = window.APP_CONFIG?.merchantCode
    if (merchantCode) {
      config.headers['X-Merchant-Code'] = merchantCode
    }

    // 添加应用标识头
    const appKey = window.APP_CONFIG?.appKey
    if (appKey) {
      config.headers['X-App-Key'] = appKey
    }
    
    // 添加认证头
    if (authStore.accessToken) {
      config.headers['access-token'] = authStore.accessToken
      config.headers['client'] = authStore.client
      config.headers['uid'] = authStore.uid
    }
    
    return config
  },
  (error) => {
    return Promise.reject(error)
  }
)

// 响应拦截器
api.interceptors.response.use(
  (response) => {
    // 更新认证 token
    const authStore = useAuthStore()
    const accessToken = response.headers['access-token']
    if (accessToken) {
      authStore.updateTokens({
        accessToken,
        client: response.headers['client'],
        uid: response.headers['uid'],
      })
    }
    
    return response
  },
  (error) => {
    const { response } = error
    
    if (response) {
      switch (response.status) {
        case 401:
          // 未授权，清除登录状态
          const authStore = useAuthStore()
          authStore.logout()
          // 小程序环境跳转到小程序首页
          if (isWechatMiniProgram()) {
            const homePath = window.APP_CONFIG?.miniProgramHomePath || '/pages/home/HomePage'
            miniProgramReLaunch(homePath)
          } else {
            router.push({ name: 'login' })
          }
          break
        case 422:
          // 表单验证错误
          const message = response.data?.message || '请求参数错误'
          showToast(message)
          break
        case 500:
          showToast('服务器错误，请稍后重试')
          break
        default:
          showToast(response.data?.message || '请求失败')
      }
    } else {
      showToast('网络连接失败')
    }
    
    return Promise.reject(error)
  }
)

export default api
