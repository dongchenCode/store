import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { authApi, type OAuthCallbackResponse } from '@/api/auth'

interface User {
  id: number
  email: string
  name: string
  avatar: string | null
  status: string
  provider?: string
  uid?: string
}

interface Token {
  accessToken: string
  client: string
  uid: string
}

const TOKEN_KEY = 'admin_auth_token'
const USER_KEY = 'admin_auth_user'
const OAUTH_STATE_KEY = 'admin_oauth_state'

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)
  const token = ref<Token | null>(null)
  const loading = ref(false)

  // 初始化
  const init = () => {
    const savedToken = localStorage.getItem(TOKEN_KEY)
    const savedUser = localStorage.getItem(USER_KEY)

    if (savedToken) {
      token.value = JSON.parse(savedToken)
    }
    if (savedUser) {
      user.value = JSON.parse(savedUser)
    }
  }

  // 计算属性
  const isAuthenticated = computed(() => !!token.value && !!user.value)

  // 登录
  const login = async (email: string, password: string) => {
    loading.value = true
    try {
      const response = await authApi.login({ email, password })

      // 从响应头获取 token
      const accessToken = response.headers['access-token']
      const client = response.headers['client']
      const uid = response.headers['uid']

      if (accessToken && client && uid) {
        token.value = { accessToken, client, uid }
        localStorage.setItem(TOKEN_KEY, JSON.stringify(token.value))
      }

      if (response.data.success) {
        user.value = response.data.data.user
        localStorage.setItem(USER_KEY, JSON.stringify(user.value))
      }

      return response.data
    } finally {
      loading.value = false
    }
  }

  // OAuth2: 发起授权
  const oauthAuthorize = async (provider: string = 'gearbox') => {
    loading.value = true
    try {
      const response = await authApi.oauthAuthorize(provider)
      if (response.data.success) {
        // 保存 state 用于后续验证
        localStorage.setItem(OAUTH_STATE_KEY, response.data.data.state)
        // 跳转到授权页面
        window.location.href = response.data.data.authorize_url
      }
      return response.data
    } finally {
      loading.value = false
    }
  }

  // OAuth2: 处理回调
  const oauthCallback = async (provider: string, code: string, state: string) => {
    loading.value = true
    try {
      // 验证 state
      const savedState = localStorage.getItem(OAUTH_STATE_KEY)
      if (savedState && savedState !== state) {
        throw new Error('State mismatch, possible CSRF attack')
      }
      localStorage.removeItem(OAUTH_STATE_KEY)

      const response = await authApi.oauthCallback(provider, code, state)

      // 从响应头获取 token（与普通登录保持一致）
      const accessToken = response.headers['access-token']
      const client = response.headers['client']
      const uid = response.headers['uid']

      if (accessToken && client && uid) {
        token.value = { accessToken, client, uid }
        localStorage.setItem(TOKEN_KEY, JSON.stringify(token.value))
      }

      if (response.data.success) {
        const userData = response.data.data.user
        user.value = {
          id: userData.id,
          email: userData.email,
          name: userData.name,
          avatar: userData.avatar,
          status: 'active',
          provider: userData.provider,
          uid: userData.uid,
        }
        localStorage.setItem(USER_KEY, JSON.stringify(user.value))
      }

      return response.data
    } finally {
      loading.value = false
    }
  }

  // 登出
  const logout = async () => {
    try {
      await authApi.logout()
    } catch {
      // 忽略错误
    } finally {
      clearLocalAuth()
    }
  }

  // 清除本地认证状态（用于 401 等场景，不调用后端 API）
  const clearLocalAuth = () => {
    user.value = null
    token.value = null
    localStorage.removeItem(TOKEN_KEY)
    localStorage.removeItem(USER_KEY)
    localStorage.removeItem(OAUTH_STATE_KEY)
  }

  // 更新 token
  const updateToken = (newToken: Token) => {
    token.value = newToken
    localStorage.setItem(TOKEN_KEY, JSON.stringify(newToken))
  }

  // 初始化
  init()

  return {
    user,
    token,
    loading,
    isAuthenticated,
    login,
    logout,
    clearLocalAuth,
    updateToken,
    oauthAuthorize,
    oauthCallback,
  }
})
