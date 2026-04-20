<template>
  <div class="team-view">
    <div class="team-stats">
      <div class="stat-item">
        <div class="stat-value">{{ currentLevel }}<span class="stat-unit">级</span></div>
        <div class="stat-label">我的层级</div>
      </div>
      <div class="stat-divider"></div>
      <div class="stat-item">
        <div class="stat-value">{{ subDistributors.length }}<span class="stat-unit">人</span></div>
        <div class="stat-label">直属下级</div>
      </div>
      <div class="stat-divider"></div>
      <div class="stat-item">
        <div class="stat-value">
          <van-icon :name="canInvite ? 'passed' : 'close'" />
        </div>
        <div class="stat-label">{{ canInvite ? '可邀请' : '已满员' }}</div>
      </div>
    </div>

    <div v-if="loading" class="loading-container">
      <van-loading size="36px" />
    </div>

    <div v-else-if="subDistributors.length > 0" class="member-list">
      <div class="list-header">直属下级分销商</div>
      <van-cell-group inset>
        <van-cell 
          v-for="member in subDistributors" 
          :key="member.id"
          :title="member.name"
          :label="formatDate(member.activated_at) + '加入'"
        >
          <template #icon>
            <van-image
              round
              width="40"
              height="40"
              :src="member.avatar || defaultAvatar"
              fit="cover"
              style="margin-right: 12px;"
            />
          </template>
          <template #value>
            <div class="member-value">
              <div class="team-count">团队 {{ member.team_count }} 人</div>
              <div class="commission">¥{{ member.total_commission.toFixed(2) }}</div>
            </div>
          </template>
        </van-cell>
      </van-cell-group>
    </div>

    <div v-else class="empty-container">
      <van-empty description="暂无下级分销商">
        <van-button v-if="canInvite" type="primary" size="small" round @click="goToShare">
          邀请好友加入
        </van-button>
      </van-empty>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import distributorApi, { type SubDistributorTreeNode } from '@/api/distributor'

const router = useRouter()
const defaultAvatar = 'https://fastly.jsdelivr.net/npm/@vant/assets/cat.jpeg'

const loading = ref(true)
const subDistributors = ref<SubDistributorTreeNode[]>([])
const currentLevel = ref(1)
const maxLevel = ref(3)
const canInvite = ref(true)

const formatDate = (dateStr: string) => {
  if (!dateStr) return ''
  return `${parseInt(dateStr.slice(5, 7))}/${parseInt(dateStr.slice(8, 10))}`
}

const loadSubDistributors = async () => {
  loading.value = true
  try {
    const res = await distributorApi.getSubDistributors()
    if (res.data.success) {
      subDistributors.value = res.data.data.tree || []
      currentLevel.value = res.data.data.current_level
      maxLevel.value = res.data.data.max_level
      canInvite.value = res.data.data.can_invite
    }
  } catch (error) {
    console.error('Failed to load team', error)
  } finally {
    loading.value = false
  }
}

const goBack = () => {
  router.push({ name: 'distribution-center' })
}

const goToShare = () => {
  router.push({ name: 'distribution-center' })
}

onMounted(() => {
  loadSubDistributors()
})
</script>

<style scoped lang="scss">
.team-view {
  min-height: 100vh;
  background: #f7f8fa;
}

.team-stats {
  display: flex;
  align-items: center;
  background: linear-gradient(135deg, #ff6034 0%, #ee0a24 100%);
  padding: 20px 16px;
  margin: 12px;
  border-radius: 12px;
  color: white;
}

.stat-item {
  flex: 1;
  text-align: center;
}

.stat-divider {
  width: 1px;
  height: 28px;
  background: rgba(255, 255, 255, 0.3);
}

.stat-value {
  font-size: 22px;
  font-weight: bold;
  margin-bottom: 4px;
  display: flex;
  align-items: center;
  justify-content: center;
}

.stat-unit {
  font-size: 12px;
  font-weight: normal;
  margin-left: 2px;
  opacity: 0.8;
}

.stat-label {
  font-size: 12px;
  opacity: 0.8;
}

.loading-container {
  display: flex;
  justify-content: center;
  padding: 60px 0;
}

.member-list {
  padding: 0 12px 20px;
}

.list-header {
  font-size: 14px;
  color: #969799;
  padding: 12px 4px;
}

.member-value {
  text-align: right;
}

.team-count {
  font-size: 13px;
  color: #323233;
}

.commission {
  font-size: 12px;
  color: #ee0a24;
  margin-top: 2px;
}

.empty-container {
  padding: 40px 20px;
}
</style>
