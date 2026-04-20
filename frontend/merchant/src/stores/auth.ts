import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { authApi, type Merchant } from '@/api/auth'

interface User {
  id: number
  email: string
  name: string
  phone: string | null
  avatar: string | null
  status: string
}

interface Token {
  accessToken: string
  client: string
  uid: string
}

const TOKEN_KEY = 'merchant_auth_token'
const USER_KEY = 'merchant_auth_user'
const MERCHANTS_KEY = 'merchant_merchants'
const CURRENT_MERCHANT_KEY = 'merchant_current'

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)
  const token = ref<Token | null>(null)
  const merchants = ref<Merchant[]>([])
  const currentMerchant = ref<Merchant | null>(null)
  const loading = ref(false)

  const init = () => {
    const savedToken = localStorage.getItem(TOKEN_KEY)
    const savedUser = localStorage.getItem(USER_KEY)
    const savedMerchants = localStorage.getItem(MERCHANTS_KEY)
    const savedCurrent = localStorage.getItem(CURRENT_MERCHANT_KEY)

    if (savedToken) token.value = JSON.parse(savedToken)
    if (savedUser) user.value = JSON.parse(savedUser)
    if (savedMerchants) merchants.value = JSON.parse(savedMerchants)
    if (savedCurrent) currentMerchant.value = JSON.parse(savedCurrent)
  }

  const isAuthenticated = computed(() => !!token.value && !!user.value)

  const login = async (email: string, password: string) => {
    loading.value = true
    try {
      const response = await authApi.login({ email, password })

      const accessToken = response.headers['access-token']
      const client = response.headers['client']
      const uid = response.headers['uid']

      if (accessToken && client && uid) {
        token.value = { accessToken, client, uid }
        localStorage.setItem(TOKEN_KEY, JSON.stringify(token.value))
      }

      if (response.data.success) {
        user.value = response.data.data.user
        merchants.value = response.data.data.merchants
        currentMerchant.value = response.data.data.primary_merchant || response.data.data.merchants[0]

        localStorage.setItem(USER_KEY, JSON.stringify(user.value))
        localStorage.setItem(MERCHANTS_KEY, JSON.stringify(merchants.value))
        localStorage.setItem(CURRENT_MERCHANT_KEY, JSON.stringify(currentMerchant.value))
      }

      return response.data
    } finally {
      loading.value = false
    }
  }

  // 仅清除本地认证状态，不发送 API 请求（用于 401 错误处理）
  const clearAuth = () => {
    user.value = null
    token.value = null
    merchants.value = []
    currentMerchant.value = null
    localStorage.removeItem(TOKEN_KEY)
    localStorage.removeItem(USER_KEY)
    localStorage.removeItem(MERCHANTS_KEY)
    localStorage.removeItem(CURRENT_MERCHANT_KEY)
  }

  const logout = async () => {
    try {
      await authApi.logout()
    } catch {
      // 忽略错误
    } finally {
      clearAuth()
    }
  }

  const updateToken = (newToken: Token) => {
    token.value = newToken
    localStorage.setItem(TOKEN_KEY, JSON.stringify(newToken))
  }

  const switchMerchant = (merchant: Merchant) => {
    currentMerchant.value = merchant
    localStorage.setItem(CURRENT_MERCHANT_KEY, JSON.stringify(merchant))
  }

  init()

  return {
    user,
    token,
    merchants,
    currentMerchant,
    loading,
    isAuthenticated,
    login,
    logout,
    clearAuth,
    updateToken,
    switchMerchant,
  }
})
