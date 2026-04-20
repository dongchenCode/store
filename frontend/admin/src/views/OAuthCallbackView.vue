<template>
  <v-app>
    <v-main class="oauth-callback-container">
      <v-container fluid class="fill-height">
        <v-row justify="center" align="center">
          <v-col cols="12" sm="8" md="4" lg="3" class="text-center">
            <template v-if="loading">
              <v-progress-circular
                indeterminate
                size="64"
                color="primary"
              />
              <p class="text-body-1 mt-4">正在登录中，请稍候...</p>
            </template>

            <template v-else-if="error">
              <v-icon size="64" color="error">mdi-alert-circle</v-icon>
              <p class="text-body-1 mt-4 text-error">{{ error }}</p>
              <v-btn
                color="primary"
                class="mt-4"
                @click="goToLogin"
              >
                返回登录
              </v-btn>
            </template>
          </v-col>
        </v-row>
      </v-container>
    </v-main>
  </v-app>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { extractErrorMessage } from '@/api'

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()

const loading = ref(true)
const error = ref('')

const goToLogin = () => {
  router.push({ name: 'login' })
}

onMounted(async () => {
  const code = route.query.code as string
  const state = route.query.state as string
  const errorParam = route.query.error as string
  const errorDescription = route.query.error_description as string

  // 检查是否有错误
  if (errorParam) {
    loading.value = false
    error.value = errorDescription || errorParam || 'OAuth 授权失败'
    return
  }

  // 检查必要参数
  if (!code) {
    loading.value = false
    error.value = '缺少授权码参数'
    return
  }

  try {
    // 调用后端接口，用 code 换取 token
    await authStore.oauthCallback('gearbox', code, state || '')
    
    // 登录成功，跳转到首页
    router.push({ name: 'dashboard' })
  } catch (err) {
    loading.value = false
    error.value = extractErrorMessage(err, 'OAuth 登录失败，请重试')
  }
})
</script>

<style scoped>
.oauth-callback-container {
  background-color: #f9fafb;
}
</style>
