<template>
  <v-app>
    <v-main class="bg-grey-lighten-4">
      <v-container class="fill-height" fluid>
        <v-row align="center" justify="center">
          <v-col cols="12" sm="8" md="4">
            <v-card class="pa-8" elevation="0">
              <div class="text-center mb-8">
                <v-icon size="48" color="primary" class="mb-4">mdi-store</v-icon>
                <h1 class="text-h5 font-weight-bold">商户中心</h1>
                <p class="text-body-2 text-grey mt-2">请登录您的商户账号</p>
              </div>

              <v-form ref="formRef" autocomplete="off" @submit.prevent="handleLogin">
                <v-text-field
                  v-model="email"
                  :rules="emailRules"
                  label="邮箱"
                  type="email"
                  prepend-inner-icon="mdi-email-outline"
                  class="mb-4"
                  :disabled="loading"
                  autocomplete="off"
                />

                <v-text-field
                  v-model="password"
                  :rules="passwordRules"
                  label="密码"
                  :type="showPassword ? 'text' : 'password'"
                  prepend-inner-icon="mdi-lock-outline"
                  :append-inner-icon="showPassword ? 'mdi-eye-off' : 'mdi-eye'"
                  class="mb-6"
                  :disabled="loading"
                  autocomplete="off"
                  @click:append-inner="showPassword = !showPassword"
                />

                <v-alert
                  v-if="errorMessage"
                  type="error"
                  variant="tonal"
                  class="mb-4"
                  closable
                  @click:close="errorMessage = ''"
                >
                  {{ errorMessage }}
                </v-alert>

                <v-btn
                  type="submit"
                  block
                  size="large"
                  color="primary"
                  :loading="loading"
                >
                  登录
                </v-btn>
              </v-form>

              <div class="text-center mt-6">
                <p class="text-caption text-grey">
                  如需帮助，请联系管理员
                </p>
              </div>
            </v-card>
          </v-col>
        </v-row>
      </v-container>
    </v-main>
  </v-app>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { extractErrorMessage } from '@/api'

const router = useRouter()
const route = useRoute()
const authStore = useAuthStore()

const formRef = ref()
const email = ref('')
const password = ref('')
const showPassword = ref(false)
const loading = ref(false)
const errorMessage = ref('')

const emailRules = [
  (v: string) => !!v || '请输入邮箱',
  (v: string) => /.+@.+\..+/.test(v) || '请输入有效的邮箱地址',
]

const passwordRules = [
  (v: string) => !!v || '请输入密码',
  (v: string) => v.length >= 6 || '密码长度至少为6位',
]

const handleLogin = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  loading.value = true
  errorMessage.value = ''

  try {
    const result = await authStore.login(email.value, password.value)
    if (result.success) {
      // 如果有 redirect 参数，跳转回之前的页面，否则跳转到首页
      const redirect = route.query.redirect as string
      router.push(redirect || { name: 'dashboard' })
    } else {
      errorMessage.value = result.message || '登录失败'
    }
  } catch (error) {
    errorMessage.value = extractErrorMessage(error, '登录失败，请检查账号密码')
  } finally {
    loading.value = false
  }
}
</script>
