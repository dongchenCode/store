<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>分销商管理</h1>
          <p>管理分销商团队和佣金</p>
        </div>
        <v-btn color="grey" variant="outlined" @click="openSettingsDialog">
          <v-icon start>mdi-cog</v-icon>
          分销设置
        </v-btn>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="keyword"
        placeholder="搜索分销商（姓名/邮箱/手机号）"
        prepend-inner-icon="mdi-magnify"
        hide-details
        clearable
        autocomplete="off"
        variant="outlined"
        rounded="lg"
        style="max-width: 300px"
        @keyup.enter="loadDistributors"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="loadDistributors">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <!-- 分销商列表 -->
    <v-data-table-server
      v-model:items-per-page="perPage"
      v-model:page="currentPage"
      :headers="headers"
      :items="distributors"
      :items-length="pagination.total_count"
      :loading="loading"
      hover
      @update:options="loadDistributors"
    >
        <template #item.user="{ item }">
          <div class="d-flex align-center ga-2 py-2">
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

        <template #item.path="{ item }">
          <span class="text-caption">{{ formatDistributorPath(item) }}</span>
        </template>

        <template #item.team_count="{ item }">
          <v-chip size="small" color="primary" variant="tonal">
            {{ item.team_count || 0 }} 人
          </v-chip>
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
    </v-data-table-server>

    <!-- 分销设置对话框 -->
    <v-dialog v-model="showSettingsDialog" max-width="500">
      <v-card>
        <v-card-title>分销设置</v-card-title>
        <v-card-text>
          <v-text-field
            v-model.number="settings.max_distributor_level"
            label="最大分销层级"
            variant="outlined"
            type="number"
            min="1"
            max="10"
            hint="分销商最多可以有多少级，默认3级"
            persistent-hint
            class="mb-4"
          />
          <v-text-field
            v-model.number="settings.parent_share_ratio"
            label="上级分成比例"
            variant="outlined"
            type="number"
            suffix="%"
            min="0"
            max="100"
            hint="分销商需要向上级分出的收益比例，默认30%"
            persistent-hint
            class="mb-4"
          />
          <v-divider class="my-4" />
          <v-text-field
            v-model.number="settings.min_withdrawal_amount"
            label="最低提现金额"
            variant="outlined"
            type="number"
            prefix="¥"
            min="0"
            class="mb-4"
          />
          <v-switch
            v-model="settings.distributor_approval_required"
            label="分销商申请需要审核"
            color="primary"
            hint="开启后，用户申请成为分销商需要审核通过"
            persistent-hint
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showSettingsDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="savingSettings" @click="saveSettings">保存</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive } from 'vue'
import { useRouter } from 'vue-router'
import { distributorsApi, distributionRulesApi, type Distributor, type DistributionSettings } from '@/api/distribution'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'

const router = useRouter()
const toast = useToastStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '分销商', disabled: true }
]

// 状态
const loading = ref(false)
const distributors = ref<Distributor[]>([])
const keyword = ref('')
const currentPage = ref(1)
const perPage = ref(20)
const pagination = reactive({
  total_count: 0
})

// 表格头
const headers = [
  { title: '分销商', key: 'user', sortable: false },
  { title: '分销链路', key: 'path', sortable: false },
  { title: '团队总数', key: 'team_count', sortable: false, width: 100 },
  { title: '加入时间', key: 'activated_at', sortable: false, width: 160 },
  { title: '操作', key: 'actions', sortable: false, width: 80 }
]

// 分销设置
const showSettingsDialog = ref(false)
const savingSettings = ref(false)
const settings = reactive<DistributionSettings>({
  rule_priority: 'product',
  min_withdrawal_amount: 100,
  distributor_approval_required: false,
  max_distributor_level: 3,
  parent_share_ratio: 30
})

// 格式化日期
const formatDate = (dateStr: string) => {
  if (!dateStr) return '-'
  const date = new Date(dateStr)
  return date.toLocaleString('zh-CN', { 
    year: 'numeric', 
    month: '2-digit', 
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit'
  })
}

// 格式化分销链路：A(1级) -> B(2级)
const formatDistributorPath = (item: Distributor) => {
  if (!item.path_info || item.path_info.length === 0) {
    return `${item.name}(1级)`
  }
  return item.path_info.map(node => `${node.name}(${node.level}级)`).join(' → ')
}

// 查看分销商详情
const viewDetail = (userNo: string) => {
  router.push({ name: 'distributor-detail', params: { id: userNo } })
}

// 加载分销商列表
const loadDistributors = async () => {
  loading.value = true
  try {
    const res = await distributorsApi.list({
      page: currentPage.value,
      per_page: perPage.value,
      keyword: keyword.value || undefined
    })
    if (res.data.success) {
      distributors.value = res.data.data.distributors || []
      pagination.total_count = res.data.meta?.pagination?.total_count || 0
    }
  } catch (error: any) {
    toast.error(error.message || '加载失败')
  } finally {
    loading.value = false
  }
}

// 打开设置对话框
const openSettingsDialog = async () => {
  try {
    const res = await distributionRulesApi.getSettings()
    if (res.data.success) {
      Object.assign(settings, res.data.data)
    }
  } catch (error) {
    console.error('Failed to load settings', error)
  }
  showSettingsDialog.value = true
}

// 保存设置
const saveSettings = async () => {
  savingSettings.value = true
  try {
    const res = await distributionRulesApi.updateSettings({
      min_withdrawal_amount: settings.min_withdrawal_amount,
      distributor_approval_required: settings.distributor_approval_required,
      max_distributor_level: settings.max_distributor_level,
      parent_share_ratio: settings.parent_share_ratio
    })
    if (res.data.success) {
      toast.success('设置已保存')
      showSettingsDialog.value = false
    }
  } catch (error: any) {
    toast.error(error.response?.data?.message || '保存失败')
  } finally {
    savingSettings.value = false
  }
}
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

.search-bar {
  display: flex;
  gap: 12px;
  align-items: center;
  margin-bottom: 16px;
  flex-wrap: wrap;
}
</style>
