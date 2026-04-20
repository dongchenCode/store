<template>
  <div class="embed-page">
    <van-loading v-if="loading" size="48" vertical>
      正在登录...
    </van-loading>
    
    <div v-else-if="error" class="error-container">
      <van-icon name="warning-o" size="64" color="#ee0a24" />
      <p class="error-message">{{ error }}</p>
      <van-button type="primary" @click="retry">重试</van-button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { showToast } from 'vant'
import { useAuthStore } from '@/stores/auth'
import api from '@/api'

const router = useRouter()
const route = useRoute()
const authStore = useAuthStore()

const loading = ref(true)
const error = ref('')

// 用 embed token 换取登录凭证
const exchangeToken = async (token: string) => {
  try {
    const response = await api.post('/auth/embed/exchange_token', { token })
    
    if (response.data.success) {
      // 保存登录信息
      authStore.setAuth(response.data.data.user, {
        accessToken: response.headers['access-token'],
        client: response.headers['client'],
        uid: response.headers['uid'],
      })
      
      // 跳转到目标页面
      const redirect = route.query.redirect as string || '/'
      router.replace(redirect)
    } else {
      error.value = response.data.message || '登录失败'
    }
  } catch (err: any) {
    const message = err.response?.data?.message || err.message || '登录失败'
    error.value = message
  } finally {
    loading.value = false
  }
}

// 重试
const retry = () => {
  const token = route.query.token as string
  if (token) {
    loading.value = true
    error.value = ''
    exchangeToken(token)
  } else {
    showToast('缺少 token 参数')
  }
}

onMounted(() => {
  const token = route.query.token as string
  
  if (!token) {
    loading.value = false
    error.value = '缺少 token 参数'
    return
  }
  
  exchangeToken(token)
})
</script>

<style scoped>
.embed-page {
  display: flex;
  align-items: center;
  justify-content: center;
  min-height: 100vh;
  background-color: #f5f5f5;
}

.error-container {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 16px;
  padding: 32px;
  text-align: center;
}

.error-message {
  color: #666;
  font-size: 14px;
  margin: 0;
}
</style>
