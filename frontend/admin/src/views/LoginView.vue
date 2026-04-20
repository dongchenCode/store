<template>
  <v-app>
    <v-main class="login-container">
      <v-container fluid class="fill-height">
        <v-row justify="center" align="center">
          <v-col cols="12" sm="8" md="4" lg="3">
            <v-card class="pa-6">
              <div class="text-center mb-6">
                <h1 class="text-h5 font-weight-bold">Deercal Admin</h1>
                <p class="text-body-2 text-grey mt-2">管理后台登录</p>
              </div>

              <!-- OAuth2 登录按钮 -->
              <v-btn
                color="primary"
                size="large"
                block
                variant="outlined"
                :loading="oauthLoading"
                class="mb-4"
                @click="handleOAuthLogin"
              >
                <v-icon start>mdi-shield-account</v-icon>
                又问集团 OAuth2 登录
              </v-btn>

              <!-- <div class="divider-with-text mb-4">
                <v-divider />
                <span class="divider-text">或</span>
                <v-divider />
              </div>

              <v-form ref="formRef" autocomplete="off" @submit.prevent="handleSubmit">
                <v-text-field
                  v-model="form.email"
                  label="邮箱"
                  type="email"
                  prepend-inner-icon="mdi-email"
                  :rules="[rules.required, rules.email]"
                  :disabled="loading"
                  autocomplete="off"
                  class="mb-2"
                />

                <v-text-field
                  v-model="form.password"
                  label="密码"
                  :type="showPassword ? 'text' : 'password'"
                  prepend-inner-icon="mdi-lock"
                  :append-inner-icon="showPassword ? 'mdi-eye-off' : 'mdi-eye'"
                  :rules="[rules.required]"
                  :disabled="loading"
                  autocomplete="off"
                  class="mb-4"
                  @click:append-inner="showPassword = !showPassword"
                />

                <v-alert
                  v-if="error"
                  type="error"
                  variant="tonal"
                  density="compact"
                  class="mb-4"
                >
                  {{ error }}
                </v-alert>

                <v-btn
                  type="submit"
                  color="primary"
                  size="large"
                  block
                  :loading="loading"
                >
                  登录
                </v-btn>
              </v-form> -->
            </v-card>
          </v-col>
        </v-row>
      </v-container>
    </v-main>
  </v-app>
</template>

<script setup lang="ts">
import { ref, reactive } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { extractErrorMessage } from '@/api'

const router = useRouter()
const authStore = useAuthStore()

const formRef = ref()
const showPassword = ref(false)
const loading = ref(false)
const oauthLoading = ref(false)
const error = ref('')

const form = reactive({
  email: '',
  password: '',
})

const rules = {
  required: (v: string) => !!v || '此字段为必填项',
  email: (v: string) => /.+@.+\..+/.test(v) || '请输入有效的邮箱地址',
}

// 普通邮箱密码登录
const handleSubmit = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  loading.value = true
  error.value = ''

  try {
    await authStore.login(form.email, form.password)
    router.push({ name: 'dashboard' })
  } catch (err) {
    error.value = extractErrorMessage(err, '登录失败，请重试')
  } finally {
    loading.value = false
  }
}

// OAuth2 登录
const handleOAuthLogin = async () => {
  oauthLoading.value = true
  error.value = ''

  try {
    await authStore.oauthAuthorize('gearbox')
    // 成功后会跳转到 OAuth2 Provider 授权页面
  } catch (err) {
    error.value = extractErrorMessage(err, 'OAuth 登录失败，请重试')
    oauthLoading.value = false
  }
}
</script>

<style scoped>
.login-container {
  background-color: #f9fafb;
}

.divider-with-text {
  display: flex;
  align-items: center;
  gap: 12px;
}

.divider-with-text .v-divider {
  flex: 1;
}

.divider-text {
  color: #9e9e9e;
  font-size: 14px;
  white-space: nowrap;
}
</style>
