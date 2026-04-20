import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { useCartStore } from './cart'

const STORAGE_KEY = 'h5_auth'

interface User {
  id: string
  email: string
  phone: string
  name: string
  avatar?: string
  is_distributor?: boolean
}

interface AuthTokens {
  accessToken: string
  client: string
  uid: string
}

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)
  const accessToken = ref('')
  const client = ref('')
  const uid = ref('')

  const isLoggedIn = computed(() => !!accessToken.value)
  const isDistributor = computed(() => !!user.value?.is_distributor)

  // 初始化
  const init = () => {
    try {
      const stored = localStorage.getItem(STORAGE_KEY)
      if (stored) {
        const data = JSON.parse(stored)
        user.value = data.user
        accessToken.value = data.accessToken || ''
        client.value = data.client || ''
        uid.value = data.uid || ''
      }
    } catch (e) {
      console.error('Failed to parse auth data:', e)
      localStorage.removeItem(STORAGE_KEY)
    }
  }

  // 保存到 localStorage
  const persist = () => {
    localStorage.setItem(STORAGE_KEY, JSON.stringify({
      user: user.value,
      accessToken: accessToken.value,
      client: client.value,
      uid: uid.value,
    }))
  }

  // 登录成功
  const setAuth = (userData: User, tokens: AuthTokens) => {
    user.value = userData
    accessToken.value = tokens.accessToken
    client.value = tokens.client
    uid.value = tokens.uid
    persist()
  }

  // 更新 tokens
  const updateTokens = (tokens: AuthTokens) => {
    accessToken.value = tokens.accessToken
    client.value = tokens.client
    uid.value = tokens.uid
    persist()
  }

  // 更新用户信息
  const updateUser = (userData: Partial<User>) => {
    if (user.value) {
      user.value = { ...user.value, ...userData }
      persist()
    }
  }

  // 登出
  const logout = () => {
    user.value = null
    accessToken.value = ''
    client.value = ''
    uid.value = ''
    localStorage.removeItem(STORAGE_KEY)
    
    // 重置购物车
    const cartStore = useCartStore()
    cartStore.reset()
  }

  // 初始化加载
  init()

  return {
    user,
    accessToken,
    client,
    uid,
    isLoggedIn,
    isDistributor,
    setAuth,
    updateTokens,
    updateUser,
    logout,
  }
})
