<template>
  <div class="invite-view">
    <!-- 加载状态 -->
    <div v-if="loading" class="loading-container">
      <van-loading size="36px" />
    </div>

    <!-- 邀请无效 -->
    <div v-else-if="!invitationInfo" class="invalid-container">
      <van-empty description="邀请码无效或已过期">
        <van-button type="primary" round @click="goHome">
          返回首页
        </van-button>
      </van-empty>
    </div>

    <!-- 邀请页面 -->
    <div v-else class="invite-content">
      <div class="invite-header">
        <div class="bg-pattern"></div>
        <div class="header-content">
          <van-image
            round
            width="80"
            height="80"
            :src="invitationInfo.distributor.avatar || defaultAvatar"
            fit="cover"
            class="inviter-avatar"
          />
          <h2 class="inviter-name">{{ invitationInfo.distributor.name }}</h2>
          <p class="invite-text">邀请您成为分销商</p>
        </div>
      </div>

      <div class="invite-body">
        <div class="benefits-card">
          <h3 class="card-title">成为分销商，您可以</h3>
          <div class="benefit-list">
            <div class="benefit-item">
              <van-icon name="gold-coin-o" size="24" color="#ff6034" />
              <span>分享商品赚取佣金</span>
            </div>
            <div class="benefit-item">
              <van-icon name="friends-o" size="24" color="#ff6034" />
              <span>邀请好友享团队收益</span>
            </div>
            <div class="benefit-item">
              <van-icon name="gift-o" size="24" color="#ff6034" />
              <span>专属折扣和优惠活动</span>
            </div>
          </div>
        </div>

        <!-- 层级限制警告 -->
        <div v-if="invitationInfo && !invitationInfo.can_invite" class="level-warning">
          <van-icon name="warning-o" size="20" />
          <span>该邀请人已达最大分销层级({{ invitationInfo.max_level }}级)，无法继续邀请新成员</span>
        </div>

        <van-button
          type="primary"
          block
          round
          size="large"
          class="apply-btn"
          :loading="applying"
          :disabled="invitationInfo && !invitationInfo.can_invite"
          @click="handleApply"
        >
          {{ invitationInfo && !invitationInfo.can_invite ? '无法加入' : '立即加入' }}
        </van-button>

        <p class="tip-text">
          点击"立即加入"即表示您同意成为分销商
        </p>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { showSuccessToast, showFailToast } from 'vant'
import distributorApi, { type InvitationInfo } from '@/api/distributor'
import { useAuthStore } from '@/stores/auth'

const router = useRouter()
const route = useRoute()
const authStore = useAuthStore()

const defaultAvatar = 'https://fastly.jsdelivr.net/npm/@vant/assets/cat.jpeg'

// 状态
const loading = ref(true)
const applying = ref(false)
const invitationInfo = ref<InvitationInfo | null>(null)
const inviteCode = ref('')

// 加载邀请信息
const loadInvitation = async () => {
  inviteCode.value = route.params.code as string
  if (!inviteCode.value) {
    loading.value = false
    return
  }

  try {
    const res = await distributorApi.getInvitation(inviteCode.value)
    if (res.data.success) {
      invitationInfo.value = res.data.data
    }
  } catch (error) {
    console.error('Failed to load invitation', error)
  } finally {
    loading.value = false
  }
}

// 申请成为分销商
const handleApply = async () => {
  // 检查登录状态
  if (!authStore.isLoggedIn) {
    // 保存邀请码到本地存储
    localStorage.setItem('pending_invite_code', inviteCode.value)
    router.push({ name: 'login' })
    return
  }

  applying.value = true
  try {
    const res = await distributorApi.apply(inviteCode.value)
    if (res.data.success) {
      showSuccessToast('恭喜您成为分销商！')
      router.push({ name: 'distribution-center' })
    }
  } catch (error: any) {
    showFailToast(error.response?.data?.message || '申请失败')
  } finally {
    applying.value = false
  }
}

// 返回首页
const goHome = () => {
  router.push({ name: 'home' })
}

onMounted(() => {
  loadInvitation()
})
</script>

<style scoped>
.invite-view {
  min-height: 100vh;
  background: #f5f5f5;
}

.loading-container {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 100vh;
}

.invalid-container {
  padding-top: 100px;
}

.invite-content {
  min-height: 100vh;
}

.invite-header {
  position: relative;
  height: 280px;
  background: linear-gradient(135deg, #ff6034 0%, #ee0a24 100%);
  overflow: hidden;
}

.bg-pattern {
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: url("data:image/svg+xml,%3Csvg width='60' height='60' viewBox='0 0 60 60' xmlns='http://www.w3.org/2000/svg'%3E%3Cg fill='none' fill-rule='evenodd'%3E%3Cg fill='%23ffffff' fill-opacity='0.1'%3E%3Cpath d='M36 34v-4h-2v4h-4v2h4v4h2v-4h4v-2h-4zm0-30V0h-2v4h-4v2h4v4h2V6h4V4h-4zM6 34v-4H4v4H0v2h4v4h2v-4h4v-2H6zM6 4V0H4v4H0v2h4v4h2V6h4V4H6z'/%3E%3C/g%3E%3C/g%3E%3C/svg%3E");
}

.header-content {
  position: relative;
  z-index: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  padding-top: 50px;
  color: white;
}

.inviter-avatar {
  border: 3px solid white;
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.15);
}

.inviter-name {
  margin: 16px 0 8px;
  font-size: 20px;
  font-weight: bold;
}

.invite-text {
  font-size: 15px;
  opacity: 0.9;
}

.invite-body {
  padding: 20px;
  margin-top: -40px;
  position: relative;
  z-index: 2;
}

.benefits-card {
  background: white;
  border-radius: 12px;
  padding: 20px;
  margin-bottom: 20px;
  box-shadow: 0 2px 12px rgba(0, 0, 0, 0.08);
}

.card-title {
  font-size: 16px;
  font-weight: bold;
  margin-bottom: 16px;
  text-align: center;
}

.benefit-list {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.benefit-item {
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 14px;
}

.apply-btn {
  margin-bottom: 16px;
}

.level-warning {
  display: flex;
  align-items: center;
  gap: 8px;
  background: #fff7e6;
  color: #fa8c16;
  padding: 12px 16px;
  border-radius: 8px;
  margin-bottom: 16px;
  font-size: 13px;
}

.tip-text {
  text-align: center;
  font-size: 12px;
  color: #999;
}
</style>
