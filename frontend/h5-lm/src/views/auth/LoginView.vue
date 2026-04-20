<template>
  <div class="login-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <div class="login-header">
      <div class="logo">
        <van-icon name="shop-o" class="logo-icon" />
      </div>
      <div class="app-name">{{ appName }}</div>
    </div>

    <div class="login-form">
      <van-form @submit="handleLogin">
        <van-cell-group inset>
          <van-field
            v-model="form.phone"
            name="phone"
            label="手机号"
            placeholder="请输入手机号"
            type="tel"
            :rules="[{ required: true, message: '请输入手机号' }]"
          />
          <van-field
            v-model="form.verification_code"
            name="verification_code"
            label="验证码"
            placeholder="请输入验证码"
            type="digit"
            maxlength="6"
            :rules="[{ required: true, message: '请输入验证码' }]"
          >
            <template #button>
              <van-button
                size="small"
                type="primary"
                :disabled="countdown > 0"
                :loading="sendingCode"
                @click="sendCode"
              >
                {{ countdown > 0 ? `${countdown}s` : '获取验证码' }}
              </van-button>
            </template>
          </van-field>
        </van-cell-group>

        <div class="form-actions">
          <van-button round block type="primary" native-type="submit" :loading="loading">
            登录
          </van-button>
        </div>
      </van-form>
    </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { showToast, showSuccessToast } from 'vant'
import { useAuthStore } from '@/stores/auth'
import authApi from '@/api/auth'
import distributorApi from '@/api/distributor'
import { showCaptcha } from '@/utils/captcha'

const router = useRouter()
const route = useRoute()
const authStore = useAuthStore()

const appName = computed(() => window.APP_CONFIG?.appName)

const form = ref({
  phone: '',
  verification_code: ''
})

const loading = ref(false)
const countdown = ref(0)
const sendingCode = ref(false)
let countdownTimer: ReturnType<typeof setInterval> | null = null

const sendCode = async () => {
  if (!form.value.phone) {
    showToast('请输入手机号')
    return
  }
  
  if (!/^1[3-9]\d{9}$/.test(form.value.phone)) {
    showToast('手机号格式不正确')
    return
  }

  sendingCode.value = true
  try {
    // 先进行图形验证码验证
    const captchaValidate = await showCaptcha()
    
    // 图形验证通过后发送短信验证码
    const res = await authApi.sendVerificationCode(form.value.phone, captchaValidate)
    if (res.data.success) {
      showToast('验证码已发送')
      countdown.value = 60
      countdownTimer = setInterval(() => {
        countdown.value--
        if (countdown.value <= 0 && countdownTimer) {
          clearInterval(countdownTimer)
          countdownTimer = null
        }
      }, 1000)
    }
  } catch (error: any) {
    // 用户取消验证时不显示错误提示
    if (error.message === '用户取消验证') {
      return
    }
    const message = error.response?.data?.error || error.message || '发送失败'
    showToast(message)
  } finally {
    sendingCode.value = false
  }
}

const handleLogin = async () => {
  loading.value = true
  try {
    const response = await authApi.login(form.value.phone, form.value.verification_code)
    
    if (response.data.success) {
      // 保存登录信息
      authStore.setAuth(response.data.data.user, {
        accessToken: response.headers['access-token'],
        client: response.headers['client'],
        uid: response.headers['uid'],
      })
      
      showToast('登录成功')
      
      // 检查是否有待处理的邀请码
      const pendingInviteCode = localStorage.getItem('pending_invite_code')
      if (pendingInviteCode) {
        localStorage.removeItem('pending_invite_code')
        try {
          const applyRes = await distributorApi.apply(pendingInviteCode)
          if (applyRes.data.success) {
            showSuccessToast('恭喜您成为分销商！')
            router.replace({ name: 'distribution-center' })
            return
          }
        } catch (applyError: any) {
          // 申请失败不阻止登录流程，继续正常跳转
          console.error('Failed to apply as distributor', applyError)
        }
      }
      
      // 跳转到来源页面或首页
      const redirect = route.query.redirect as string
      router.replace(redirect || '/')
    }
  } catch (error: any) {
    const message = error.response?.data?.message || '登录失败'
    showToast(message)
  } finally {
    loading.value = false
  }
}
</script>

<style scoped lang="scss">
.login-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: #fff;
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
  padding: 48px 24px;
}

.login-header {
  text-align: center;
  margin-bottom: 48px;
  
  .logo {
    width: 80px;
    height: 80px;
    margin: 0 auto 16px;
    background: linear-gradient(135deg, #1989fa 0%, #0076e4 100%);
    border-radius: 20px;
    display: flex;
    align-items: center;
    justify-content: center;
    
    .logo-icon {
      font-size: 40px;
      color: #fff;
    }
  }
  
  .app-name {
    font-size: 24px;
    font-weight: 500;
    color: var(--text-color);
  }
}

.form-actions {
  padding: 24px 16px;
}

.login-footer {
  text-align: center;
  margin-top: 24px;
  font-size: 14px;
  
  .footer-text {
    color: var(--text-color-secondary);
  }
  
  .footer-link {
    color: var(--primary-color);
    margin-left: 4px;
  }
}
</style>
