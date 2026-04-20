<template>
  <div class="distribution-center">
    <!-- 加载状态 -->
    <van-loading v-if="loading" class="page-loading" />

    <!-- 未成为分销商 -->
    <div v-else-if="!isDistributor" class="not-distributor">
      <van-empty description="您还不是分销商">
        <van-button type="primary" round @click="showApplyDialog = true">
          立即申请
        </van-button>
      </van-empty>
    </div>

    <!-- 分销商页面 -->
    <div v-else class="distributor-content">
      <!-- 统计卡片 -->
      <div class="stats-card">
        <div class="stats-header">
          <div class="user-info">
            <van-image
              round
              width="56"
              height="56"
              :src="distributorInfo.avatar || defaultAvatar"
              fit="cover"
              class="user-avatar"
            />
            <div class="user-name">
              <div class="name">{{ distributorInfo.name }}</div>
              <div class="level-badge">
                <van-icon name="vip-card-o" />
                <span>{{ distributorInfo.distributor_level }}级分销商</span>
              </div>
            </div>
          </div>
        </div>

        <div class="stats-grid">
          <div class="stat-item">
            <div class="stat-value">¥{{ distributorInfo.total_commission_earned?.toFixed(2) || '0.00' }}</div>
            <div class="stat-label">累计佣金</div>
          </div>
          <div class="stat-item">
            <div class="stat-value">¥{{ distributorInfo.available_commission?.toFixed(2) || '0.00' }}</div>
            <div class="stat-label">可提现</div>
          </div>
          <div class="stat-item">
            <div class="stat-value">¥{{ distributorInfo.pending_commission?.toFixed(2) || '0.00' }}</div>
            <div class="stat-label">待结算</div>
          </div>
        </div>

        <!-- 邀请入口 -->
        <div v-if="distributorInfo.can_invite" class="invite-action">
          <div class="invite-code-section">
            <span class="invite-label">邀请码</span>
            <span class="invite-code">{{ distributorInfo.invitation_code }}</span>
            <div class="copy-btn" @click="copyInviteCode">
            <van-icon name="records" />
            </div>
          </div>
          <div class="invite-btn" @click="showShareDialog = true">
            <van-icon name="friends-o" />
            <span>邀请好友</span>
          </div>
        </div>
      </div>

      <!-- 层级说明 -->
      <div v-if="!distributorInfo.can_invite" class="level-notice">
        <van-icon name="info-o" />
        <span>您已达最大分销层级({{ distributorInfo.max_level }}级)，无法继续邀请新成员</span>
      </div>

      <!-- 功能入口 -->
      <van-cell-group inset class="function-group">
        <van-cell title="我的团队" is-link @click="goToTeam">
          <template #value>
            <span class="team-count">{{ distributorInfo.team_count || 0 }} 人</span>
          </template>
        </van-cell>
        <van-cell title="推荐订单" is-link @click="goToOrders">
          <template #value>
            <span class="order-count">{{ distributorInfo.total_orders_count || 0 }} 单</span>
          </template>
        </van-cell>
        <van-cell title="佣金记录" is-link @click="goToCommissions" />
      </van-cell-group>

      <!-- 上级分销商 -->
      <van-cell-group v-if="distributorInfo.parent_distributor" inset>
        <van-cell title="我的推荐人" :value="distributorInfo.parent_distributor.name" />
      </van-cell-group>
    </div>

    <!-- 申请分销商对话框 -->
    <van-dialog
      v-model:show="showApplyDialog"
      title="申请成为分销商"
      show-cancel-button
      :before-close="handleApply"
    >
      <div class="apply-content">
        <van-field
          v-model="inviteCode"
          label="邀请码"
          placeholder="请输入邀请码（选填）"
          clearable
        />
        <p class="apply-tip">成为分销商后，您可以通过分享商品获得佣金</p>
      </div>
    </van-dialog>

    <!-- 邀请好友弹窗 -->
    <van-popup
      v-model:show="showShareDialog"
      round
      position="bottom"
      safe-area-inset-bottom
      :style="{ minHeight: '50%' }"
    >
      <div class="share-popup">
        <div class="share-header">
          <div class="share-title">邀请好友加入</div>
          <div class="share-subtitle">分享专属邀请码，好友下单你赚佣金</div>
        </div>
        
        <div class="share-code-card">
          <div class="code-label">我的专属邀请码</div>
          <div class="code-value">{{ distributorInfo.invitation_code }}</div>
          <div class="code-tip">好友注册时填写此邀请码即可成为你的下级</div>
        </div>

        <div class="share-link-section">
          <div class="link-label">邀请链接</div>
          <div class="link-value">{{ inviteLink }}</div>
        </div>

        <div class="share-actions">
          <div class="share-btn copy-link" @click="copyInviteLink">
            <van-icon name="link-o" />
            <span>复制链接</span>
          </div>
          <div class="share-btn copy-code" @click="copyInviteCode">
            <van-icon name="orders-o" />
            <span>复制邀请码</span>
          </div>
        </div>

        <div class="share-close" @click="showShareDialog = false">
          <van-icon name="cross" />
        </div>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { showSuccessToast, showFailToast } from 'vant'
import distributorApi, { type DistributorInfo } from '@/api/distributor'

const router = useRouter()

const defaultAvatar = 'https://fastly.jsdelivr.net/npm/@vant/assets/cat.jpeg'

// 返回用户中心
const goBack = () => {
  router.push({ name: 'profile' })
}

// 状态
const loading = ref(true)
const isDistributor = ref(false)
const distributorInfo = ref<DistributorInfo>({} as DistributorInfo)

// 对话框
const showApplyDialog = ref(false)
const showShareDialog = ref(false)
const inviteCode = ref('')

// 邀请链接
const inviteLink = computed(() => {
  return `${window.location.origin}/invite/${distributorInfo.value.invitation_code}`
})

// 加载分销商信息
const loadDistributorInfo = async () => {
  loading.value = true
  try {
    const res = await distributorApi.getInfo()
    if (res.data.success) {
      isDistributor.value = true
      distributorInfo.value = res.data.data
    }
  } catch (error: any) {
    if (error.response?.status === 404) {
      isDistributor.value = false
    }
  } finally {
    loading.value = false
  }
}

// 申请成为分销商
const handleApply = async (action: string) => {
  if (action !== 'confirm') return true
  
  try {
    const res = await distributorApi.apply(inviteCode.value || undefined)
    if (res.data.success) {
      showSuccessToast('申请成功')
      isDistributor.value = true
      distributorInfo.value = res.data.data
      return true
    }
    return false
  } catch (error: any) {
    showFailToast(error.response?.data?.message || '申请失败')
    return false
  }
}

// 复制邀请码
const copyInviteCode = async () => {
  try {
    await navigator.clipboard.writeText(distributorInfo.value.invitation_code)
    showSuccessToast('已复制邀请码')
  } catch {
    showFailToast('复制失败')
  }
}

// 复制邀请链接
const copyInviteLink = async () => {
  try {
    await navigator.clipboard.writeText(inviteLink.value)
    showSuccessToast('链接已复制')
  } catch {
    showFailToast('复制失败')
  }
}

// 跳转到团队页面
const goToTeam = () => {
  router.push({ name: 'distributor-team' })
}

// 跳转到订单页面
const goToOrders = () => {
  router.push({ name: 'orders' })
}

// 跳转到佣金记录
const goToCommissions = () => {
  router.push({ name: 'distributor-commissions' })
}

onMounted(() => {
  loadDistributorInfo()
})
</script>

<style scoped lang="scss">
.distribution-center {
  min-height: 100vh;
  background: #f5f5f5;
}

.page-loading {
  display: flex;
  justify-content: center;
  padding: 100px 0;
}

.not-distributor {
  padding-top: 100px;
}

.distributor-content {
  padding: 12px;
}

.stats-card {
  background: linear-gradient(135deg, #ff6034 0%, #ee0a24 100%);
  border-radius: 12px;
  padding: 16px;
  color: white;
  margin-bottom: 12px;
}

.stats-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 20px;
}

.user-info {
  display: flex;
  align-items: center;
  gap: 12px;
}

.user-avatar {
  border: 2px solid rgba(255, 255, 255, 0.3);
}

.user-name .name {
  font-size: 18px;
  font-weight: bold;
  margin-bottom: 6px;
}

.level-badge {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  padding: 3px 10px;
  background: rgba(255, 255, 255, 0.2);
  border-radius: 12px;
  font-size: 12px;
  
  .van-icon {
    font-size: 14px;
  }
}

.stats-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 12px;
  text-align: center;
}

.stat-item .stat-value {
  font-size: 20px;
  font-weight: bold;
  margin-bottom: 4px;
}

.stat-item .stat-label {
  font-size: 12px;
  opacity: 0.8;
}

.invite-action {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-top: 16px;
  padding-top: 16px;
  border-top: 1px solid rgba(255, 255, 255, 0.2);
}

.invite-code-section {
  display: flex;
  align-items: center;
  gap: 8px;
  flex: 1;
}

.invite-label {
  font-size: 12px;
  opacity: 0.8;
}

.invite-code {
  font-size: 16px;
  font-weight: bold;
  letter-spacing: 1px;
}

.copy-btn {
  width: 28px;
  height: 28px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: rgba(255, 255, 255, 0.25);
  border-radius: 50%;
  cursor: pointer;
  
  .van-icon {
    font-size: 14px;
    color: #fff;
  }
  
  &:active {
    background: rgba(255, 255, 255, 0.4);
  }
}

.invite-btn {
  display: flex;
  align-items: center;
  gap: 4px;
  padding: 8px 16px;
  background: #fff;
  color: #ee0a24;
  border-radius: 20px;
  font-size: 13px;
  font-weight: 500;
  cursor: pointer;
  
  .van-icon {
    font-size: 16px;
  }
  
  &:active {
    opacity: 0.9;
  }
}

.function-group {
  margin-bottom: 12px;
}

.level-notice {
  display: flex;
  align-items: center;
  gap: 8px;
  background: #fff7e6;
  color: #fa8c16;
  margin: 12px;
  padding: 12px 16px;
  border-radius: 8px;
  font-size: 13px;
}

.team-count,
.order-count {
  color: #ee0a24;
}

.apply-content {
  padding: 16px;
}

.apply-tip {
  margin: 12px 0 0;
  font-size: 12px;
  color: #999;
  text-align: center;
}

/* 邀请弹窗样式 */
.share-popup {
  padding: 24px 16px;
  position: relative;
}

.share-header {
  text-align: center;
  margin-bottom: 24px;
}

.share-title {
  font-size: 20px;
  font-weight: bold;
  color: #333;
  margin-bottom: 8px;
}

.share-subtitle {
  font-size: 13px;
  color: #999;
}

.share-code-card {
  background: linear-gradient(135deg, #ff6034 0%, #ee0a24 100%);
  border-radius: 12px;
  padding: 20px;
  text-align: center;
  color: #fff;
  margin-bottom: 16px;
}

.code-label {
  font-size: 12px;
  opacity: 0.8;
  margin-bottom: 8px;
}

.code-value {
  font-size: 28px;
  font-weight: bold;
  letter-spacing: 4px;
  margin-bottom: 8px;
}

.code-tip {
  font-size: 11px;
  opacity: 0.7;
}

.share-link-section {
  background: #f5f5f5;
  border-radius: 8px;
  padding: 12px;
  margin-bottom: 20px;
}

.link-label {
  font-size: 12px;
  color: #999;
  margin-bottom: 4px;
}

.link-value {
  font-size: 13px;
  color: #333;
  word-break: break-all;
}

.share-actions {
  display: flex;
  gap: 12px;
}

.share-btn {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
  padding: 14px;
  border-radius: 8px;
  font-size: 14px;
  font-weight: 500;
  cursor: pointer;
  
  .van-icon {
    font-size: 18px;
  }
  
  &:active {
    opacity: 0.9;
  }
}

.copy-link {
  background: linear-gradient(135deg, #ff6034 0%, #ee0a24 100%);
  color: #fff;
}

.copy-code {
  background: #fff;
  color: #ee0a24;
  border: 1px solid #ee0a24;
}

.share-close {
  position: absolute;
  top: 16px;
  right: 16px;
  width: 28px;
  height: 28px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: #f5f5f5;
  border-radius: 50%;
  cursor: pointer;
  
  .van-icon {
    font-size: 14px;
    color: #999;
  }
}
</style>
