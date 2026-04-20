<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>分销商详情</h1>
          <p v-if="distributor">{{ distributor.name }} - {{ distributor.level }}级分销商</p>
        </div>
        <v-btn variant="text" @click="goBack">
          <v-icon start>mdi-arrow-left</v-icon>
          返回列表
        </v-btn>
      </div>
    </div>

    <div v-if="loading" class="text-center py-8">
      <v-progress-circular indeterminate />
    </div>

    <template v-else-if="distributor">
      <v-row>
        <v-col cols="12" md="8">
          <!-- 分销链路 -->
          <v-card class="mb-4">
            <v-card-title>分销链路</v-card-title>
            <v-card-text>
              <div class="path-chain">
                <template v-for="(node, index) in distributor.path_info" :key="node.user_no">
                  <v-chip
                    :color="node.user_no === distributor.user_no ? 'primary' : 'default'"
                    :variant="node.user_no === distributor.user_no ? 'elevated' : 'tonal'"
                    :class="node.user_no !== distributor.user_no ? 'clickable-chip' : ''"
                    @click="node.user_no !== distributor.user_no && viewDetail(node.user_no)"
                  >
                    {{ node.name }}（{{ node.level }}级）
                  </v-chip>
                  <v-icon v-if="index < distributor.path_info.length - 1" class="mx-2">
                    mdi-arrow-right
                  </v-icon>
                </template>
              </div>
            </v-card-text>
          </v-card>

          <!-- 直属下级列表 -->
          <v-card>
            <v-card-title class="d-flex align-center">
              直属下级
              <v-chip size="small" class="ml-2">{{ subDistributors.length }}</v-chip>
            </v-card-title>
            <v-card-text>
              <v-data-table
                :headers="subHeaders"
                :items="subDistributors"
                :loading="loadingSubs"
                density="comfortable"
              >
                <template #item.user="{ item }">
                  <div class="d-flex align-center ga-3 py-2">
                    <v-avatar size="40">
                      <v-img v-if="item.avatar" :src="item.avatar" />
                      <v-icon v-else>mdi-account</v-icon>
                    </v-avatar>
                    <div>
                      <div class="font-weight-medium">{{ item.name }}</div>
                      <div class="text-caption text-grey">{{ item.email || item.phone }}</div>
                    </div>
                  </div>
                </template>

                <template #item.level="{ item }">
                  <v-chip size="small" :color="getLevelColor(item.level)">
                    {{ item.level }}级
                  </v-chip>
                </template>

                <template #item.team_count="{ item }">
                  {{ item.team_count }} 人
                </template>

                <template #item.total_commission="{ item }">
                  <span class="text-success">¥{{ item.total_commission.toFixed(2) }}</span>
                </template>

                <template #item.activated_at="{ item }">
                  {{ formatDate(item.activated_at) }}
                </template>

                <template #item.actions="{ item }">
                  <v-btn
                    icon
                    size="small"
                    variant="text"
                    color="primary"
                    @click="viewDetail(item.user_no)"
                  >
                    <v-icon>mdi-eye</v-icon>
                    <v-tooltip activator="parent" location="top">查看详情</v-tooltip>
                  </v-btn>
                </template>

                <template #no-data>
                  <div class="text-center text-grey py-8">暂无直属下级</div>
                </template>
              </v-data-table>
            </v-card-text>
          </v-card>
        </v-col>

        <v-col cols="12" md="4">
          <!-- 分销商信息 -->
          <v-card class="mb-4">
            <v-card-title>分销商信息</v-card-title>
            <v-card-text>
              <v-list density="compact">
                <v-list-item>
                  <template #prepend><span class="text-grey">层级</span></template>
                  <template #append>
                    <v-chip :color="getLevelColor(distributor.level)" size="small" variant="tonal">
                      {{ distributor.level }}级分销商
                    </v-chip>
                  </template>
                </v-list-item>
                <v-divider class="my-2" />
                <v-list-item>
                  <template #prepend><span class="text-grey">直属下级</span></template>
                  <template #append>{{ distributor.sub_distributors_count }} 人</template>
                </v-list-item>
                <v-list-item>
                  <template #prepend><span class="text-grey">团队总数</span></template>
                  <template #append>{{ distributor.team_count }} 人</template>
                </v-list-item>
                <v-list-item>
                  <template #prepend><span class="text-grey">推荐订单</span></template>
                  <template #append>{{ distributor.orders_count }} 单</template>
                </v-list-item>
                <v-divider class="my-2" />
                <v-list-item>
                  <template #prepend><span class="text-grey">加入时间</span></template>
                  <template #append>{{ formatDate(distributor.activated_at) }}</template>
                </v-list-item>
              </v-list>
            </v-card-text>
          </v-card>

          <!-- 佣金信息 -->
          <v-card class="mb-4">
            <v-card-title>佣金信息</v-card-title>
            <v-card-text>
              <v-list density="compact">
                <v-list-item>
                  <template #prepend><span class="text-grey">累计佣金</span></template>
                  <template #append>
                    <span class="text-success font-weight-bold">¥{{ distributor.total_commission_earned.toFixed(2) }}</span>
                  </template>
                </v-list-item>
                <v-list-item>
                  <template #prepend><span class="text-grey">可提现</span></template>
                  <template #append>
                    <span class="font-weight-medium">¥{{ distributor.available_commission.toFixed(2) }}</span>
                  </template>
                </v-list-item>
              </v-list>
            </v-card-text>
          </v-card>

          <!-- 上级分销商 -->
          <v-card v-if="distributor.parent_distributor" class="mb-4">
            <v-card-title>上级分销商</v-card-title>
            <v-card-text>
              <div 
                class="d-flex align-center ga-3 parent-link"
                @click="viewDetail(distributor.parent_distributor.id)"
              >
                <v-avatar size="40" color="grey-lighten-3">
                  <v-icon>mdi-account</v-icon>
                </v-avatar>
                <div class="flex-grow-1">
                  <div class="font-weight-medium">{{ distributor.parent_distributor.name }}</div>
                  <div class="text-caption text-grey">点击查看详情</div>
                </div>
                <v-icon color="grey">mdi-chevron-right</v-icon>
              </div>
            </v-card-text>
          </v-card>

          <!-- 邀请码 -->
          <v-card>
            <v-card-title>邀请码</v-card-title>
            <v-card-text>
              <div class="invitation-code">
                {{ distributor.invitation_code || '-' }}
              </div>
            </v-card-text>
          </v-card>
        </v-col>
      </v-row>
    </template>

    <v-card v-else>
      <v-card-text class="text-center py-8">
        <v-icon size="64" color="grey">mdi-account-off</v-icon>
        <div class="text-h6 mt-4">未找到该分销商</div>
        <v-btn class="mt-4" @click="goBack">返回列表</v-btn>
      </v-card-text>
    </v-card>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { distributorsApi, type Distributor } from '@/api/distribution'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()

// 下级分销商类型
interface SubDistributor {
  id: string
  user_no: string
  name: string
  email: string
  phone: string
  avatar: string | null
  level: number
  activated_at: string
  total_commission: number
  team_count: number
}

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '分销商', to: { name: 'distributors' } },
  { title: '详情', disabled: true }
]

const loading = ref(true)
const distributor = ref<Distributor | null>(null)
const subDistributors = ref<SubDistributor[]>([])
const loadingSubs = ref(false)

const subHeaders = [
  { title: '分销商', key: 'user', sortable: false },
  { title: '层级', key: 'level', sortable: false, width: 80 },
  { title: '团队', key: 'team_count', sortable: false, width: 80 },
  { title: '佣金', key: 'total_commission', sortable: false, width: 100 },
  { title: '加入时间', key: 'activated_at', sortable: false, width: 120 },
  { title: '操作', key: 'actions', sortable: false, width: 60 }
]

const formatDate = (dateStr: string) => {
  if (!dateStr) return '-'
  const date = new Date(dateStr)
  return date.toLocaleString('zh-CN', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit'
  })
}

const getLevelColor = (level: number) => {
  const colors: Record<number, string> = { 1: 'primary', 2: 'success', 3: 'warning' }
  return colors[level] || 'grey'
}

const loadDistributor = async (id: string) => {
  loading.value = true
  try {
    // 获取分销商详情
    const res = await distributorsApi.get(id)
    if (res.data.success) {
      distributor.value = res.data.data
      // 加载直属下级
      loadSubDistributors(id)
    }
  } catch (error: any) {
    toast.error(error.message || '加载失败')
    distributor.value = null
  } finally {
    loading.value = false
  }
}

const loadSubDistributors = async (id: string) => {
  loadingSubs.value = true
  try {
    const res = await distributorsApi.subDistributors(id)
    if (res.data.success) {
      subDistributors.value = res.data.data.sub_distributors || []
    }
  } catch (error: any) {
    console.error('Failed to load sub distributors', error)
  } finally {
    loadingSubs.value = false
  }
}

const goBack = () => {
  router.push({ name: 'distributors' })
}

const viewDetail = (userNo: string) => {
  router.push({ name: 'distributor-detail', params: { id: userNo } })
}

// 监听路由参数变化（点击下级详情时）
watch(() => route.params.id, (newId) => {
  if (newId && typeof newId === 'string') {
    loadDistributor(newId)
  }
})

onMounted(() => {
  const id = route.params.id as string
  if (id) {
    loadDistributor(id)
  }
})
</script>

<style scoped>
.page-container {
  padding: 24px;
}

.page-header {
  margin-bottom: 24px;
}

.page-header h1 {
  font-size: 1.5rem;
  font-weight: 500;
  margin: 0;
}

.page-header p {
  color: #757575;
  margin: 4px 0 0;
  font-size: 0.875rem;
}

.path-chain {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px;
}

.clickable-chip {
  cursor: pointer;
}

.clickable-chip:hover {
  opacity: 0.8;
}

.parent-link {
  cursor: pointer;
  padding: 8px;
  border-radius: 8px;
  transition: background-color 0.2s;
}

.parent-link:hover {
  background-color: #f5f5f5;
}

.invitation-code {
  font-size: 1.5rem;
  font-weight: bold;
  text-align: center;
  padding: 16px;
  background: #f5f5f5;
  border-radius: 8px;
  letter-spacing: 4px;
  font-family: monospace;
}
</style>
