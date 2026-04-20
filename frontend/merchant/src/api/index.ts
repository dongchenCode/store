import axios from 'axios'
import type { AxiosInstance, InternalAxiosRequestConfig, AxiosResponse, AxiosError } from 'axios'
import { useAuthStore } from '@/stores/auth'
import { useToastStore } from '@/stores/toast'
import router from '@/router'

// API 错误响应格式
interface ApiErrorResponse {
  success: false
  message?: string
  error?: string
  errors?: string[]
}

const api: AxiosInstance = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || '/api/merchant',
  timeout: 30000,
  headers: {
    'Content-Type': 'application/json',
  },
})

// 防止多个 401 同时触发重复跳转登录页
let isRedirectingToLogin = false

api.interceptors.request.use(
  (config: InternalAxiosRequestConfig) => {
    const authStore = useAuthStore()
    const token = authStore.token

    if (token) {
      config.headers['access-token'] = token.accessToken
      config.headers['client'] = token.client
      config.headers['uid'] = token.uid
    }

    // 添加当前商户 Code
    if (authStore.currentMerchant) {
      config.headers['X-Merchant-Code'] = authStore.currentMerchant.code
    }

    return config
  },
  (error) => {
    return Promise.reject(error)
  }
)

api.interceptors.response.use(
  (response: AxiosResponse) => {
    const authStore = useAuthStore()
    const accessToken = response.headers['access-token']
    const client = response.headers['client']
    const uid = response.headers['uid']

    if (accessToken && client && uid) {
      authStore.updateToken({ accessToken, client, uid })
    }

    return response
  },
  (error: AxiosError<ApiErrorResponse>) => {
    const toastStore = useToastStore()
    
    if (error.response?.status === 401) {
      const authStore = useAuthStore()
      authStore.clearAuth()
      if (!isRedirectingToLogin) {
        isRedirectingToLogin = true
        router.push({ name: 'login', query: { redirect: router.currentRoute.value.fullPath } }).finally(() => {
          isRedirectingToLogin = false
        })
      }
      return Promise.reject(error)
    } else if (error.response?.data) {
      // 显示后端返回的错误信息：message + error + errors 都展示
      const data = error.response.data
      const errorParts: string[] = []
      
      if (data.message) {
        errorParts.push(data.message)
      }
      if (data.error) {
        errorParts.push(data.error)
      }
      if (data.errors && data.errors.length > 0) {
        errorParts.push(data.errors.join('；'))
      }
      
      const errorMessage = errorParts.length > 0 
        ? errorParts.join('；') 
        : '请求失败，请稍后重试'
      
      toastStore.error(errorMessage)
    } else if (error.message) {
      // 网络错误等
      if (error.message.includes('timeout')) {
        toastStore.error('请求超时，请稍后重试')
      } else if (error.message.includes('Network Error')) {
        toastStore.error('网络错误，请检查网络连接')
      } else {
        toastStore.error(error.message)
      }
    }
    
    return Promise.reject(error)
  }
)

/**
 * 从 axios 错误中提取错误消息
 * 用于需要在页面内显示错误信息的场景（如对话框内的错误提示）
 * 注意：axios 拦截器已统一显示 toast，此函数仅用于特殊场景
 */
export function extractErrorMessage(error: unknown, defaultMessage = '操作失败'): string {
  const axiosError = error as AxiosError<ApiErrorResponse>
  if (axiosError?.response?.data) {
    const data = axiosError.response.data
    const errorParts: string[] = []
    
    if (data.message) {
      errorParts.push(data.message)
    }
    if (data.error) {
      errorParts.push(data.error)
    }
    if (data.errors && data.errors.length > 0) {
      errorParts.push(data.errors.join('；'))
    }
    
    if (errorParts.length > 0) {
      return errorParts.join('；')
    }
  }
  return defaultMessage
}

export default api
