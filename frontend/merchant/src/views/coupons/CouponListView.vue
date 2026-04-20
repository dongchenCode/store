<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>优惠券管理</h1>
          <p>创建和管理优惠券，吸引用户下单</p>
        </div>
        <v-btn color="primary" :to="{ name: 'coupon-new' }">
          <v-icon start>mdi-plus</v-icon>
          创建优惠券
        </v-btn>
      </div>
    </div>

    <div class="search-bar">
      <v-select
        v-model="filters.status"
        :items="statusFilterOptions"
        placeholder="状态筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
        @update:model-value="loadData"
      />
      <v-select
        v-model="filters.coupon_type"
        :items="couponTypeOptions"
        item-title="title"
        item-value="value"
        placeholder="类型筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
        @update:model-value="loadData"
      />
      <v-select
        v-model="filters.scene"
        :items="sceneFilterOptions"
        placeholder="场景筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
        @update:model-value="loadData"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="loadData">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      :headers="headers"
      :items="coupons"
      :items-length="total"
      :loading="loading"
      :page="page"
      :items-per-page="perPage"
      @update:page="page = $event"
      @update:items-per-page="perPage = $event"
      hover
    >
        <!-- 名称 -->
        <template #item.name="{ item }">
          <div>
            <div class="font-weight-medium">{{ item.name }}</div>
            <div class="text-caption text-grey">{{ item.coupon_no }}</div>
          </div>
        </template>

        <!-- 类型 -->
        <template #item.coupon_type="{ item }">
          <v-chip size="small" variant="tonal">
            {{ formatCouponType(item.coupon_type) }}
          </v-chip>
        </template>

        <!-- 优惠 -->
        <template #item.discount="{ item }">
          <span class="text-primary font-weight-medium">{{ formatDiscount(item) }}</span>
          <div class="text-caption text-grey">{{ formatMinAmount(item) }}</div>
        </template>

        <!-- 库存 -->
        <template #item.quantity="{ item }">
          <div>
            <span>已领 {{ item.received_quantity }}</span>
            <span class="mx-1">/</span>
            <span>{{ item.total_quantity ?? '不限' }}</span>
          </div>
          <div class="text-caption text-grey">已用 {{ item.used_quantity }}</div>
        </template>

        <!-- 有效期 -->
        <template #item.validity="{ item }">
          <template v-if="item.validity_type === 'fixed_period'">
            <div class="text-caption">{{ formatDate(item.valid_from) }}</div>
            <div class="text-caption">至 {{ formatDate(item.valid_until) }}</div>
          </template>
          <template v-else>
            <span>领取后 {{ item.valid_days }} 天</span>
          </template>
        </template>

        <!-- 场景 -->
        <template #item.scene="{ item }">
          <v-chip 
            :color="formatScene(item.scene).color" 
            size="small" 
            variant="flat"
          >
            {{ formatScene(item.scene).title }}
          </v-chip>
        </template>

        <!-- 状态 -->
        <template #item.status="{ item }">
          <v-chip :color="formatStatus(item.status).color" size="small" variant="flat">
            {{ formatStatus(item.status).title }}
          </v-chip>
        </template>

        <!-- 操作 -->
        <template #item.actions="{ item }">
          <div class="d-flex align-center justify-center" style="white-space: nowrap;">
          <v-btn
            icon
            variant="text"
            size="small"
            :to="{ name: 'coupon-edit', params: { id: item.id } }"
            :disabled="item.status === 'active'"
          >
            <v-icon size="18">mdi-pencil</v-icon>
            <v-tooltip activator="parent" location="top">编辑</v-tooltip>
          </v-btn>

          <v-btn
            v-if="item.status === 'active' || item.status === 'draft'"
            icon
            variant="text"
            size="small"
            color="primary"
            :to="{ name: 'coupon-distribute', params: { id: item.id } }"
          >
            <v-icon size="18">mdi-send</v-icon>
            <v-tooltip activator="parent" location="top">发放</v-tooltip>
          </v-btn>

          <v-btn
            v-if="item.status === 'draft' || item.status === 'paused'"
            icon
            variant="text"
            size="small"
            color="success"
            @click="handleActivate(item)"
          >
            <v-icon size="18">mdi-play</v-icon>
            <v-tooltip activator="parent" location="top">激活</v-tooltip>
          </v-btn>

          <v-btn
            v-if="item.status === 'active'"
            icon
            variant="text"
            size="small"
            color="warning"
            @click="handlePause(item)"
          >
            <v-icon size="18">mdi-pause</v-icon>
            <v-tooltip activator="parent" location="top">暂停</v-tooltip>
          </v-btn>

          <v-btn
            v-if="item.status !== 'finished'"
            icon
            variant="text"
            size="small"
            color="error"
            @click="handleFinish(item)"
          >
            <v-icon size="18">mdi-stop</v-icon>
            <v-tooltip activator="parent" location="top">结束</v-tooltip>
          </v-btn>

          <v-btn
            v-if="item.status === 'draft'"
            icon
            variant="text"
            size="small"
            color="error"
            @click="handleDelete(item)"
          >
            <v-icon size="18">mdi-delete</v-icon>
            <v-tooltip activator="parent" location="top">删除</v-tooltip>
          </v-btn>
          </div>
        </template>
      </v-data-table-server>

    <!-- 确认对话框 -->
    <v-dialog v-model="confirmDialog" max-width="400">
      <v-card>
        <v-card-title>{{ confirmTitle }}</v-card-title>
        <v-card-text>{{ confirmMessage }}</v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="confirmDialog = false">取消</v-btn>
          <v-btn :color="confirmColor" variant="flat" @click="confirmAction">确定</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue'
import { useToastStore } from '@/stores/toast'
import { useEnumsStore } from '@/stores/enums'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { computed } from 'vue'
import {
  getCoupons,
  deleteCoupon,
  activateCoupon,
  pauseCoupon,
  finishCoupon,
  formatCouponType,
  formatDiscount,
  formatMinAmount,
  formatStatus,
  formatScene,
  couponTypeOptions,
  type Coupon,
} from '@/api/coupons'

const toast = useToastStore()
const enumsStore = useEnumsStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '优惠券管理', disabled: true }
]

// 从 store 获取状态筛选选项
const statusFilterOptions = computed(() => enumsStore.couponStatusOptions)

// 场景筛选选项（暂保留本地配置，后端未提供 scene 枚举）
const sceneFilterOptions = [
  { value: 'general', title: '通用领取' },
  { value: 'new_user', title: '新用户注册' },
  { value: 'activity', title: '活动赠送' },
  { value: 'targeted', title: '定向发放' },
]

// 表头
const headers: any[] = [
  { title: '优惠券', key: 'name', sortable: false },
  { title: '类型', key: 'coupon_type', sortable: false, width: 100 },
  { title: '优惠', key: 'discount', sortable: false },
  { title: '场景', key: 'scene', sortable: false, width: 100 },
  { title: '库存', key: 'quantity', sortable: false },
  { title: '有效期', key: 'validity', sortable: false },
  { title: '状态', key: 'status', sortable: false, width: 90 },
  { title: '操作', key: 'actions', sortable: false, width: 200, align: 'center' },
]

// 数据
const coupons = ref<Coupon[]>([])
const loading = ref(false)
const page = ref(1)
const perPage = ref(20)
const total = ref(0)

// 筛选
const filters = ref({
  status: null as string | null,
  coupon_type: null as string | null,
  scene: null as string | null,
})

// 确认对话框
const confirmDialog = ref(false)
const confirmTitle = ref('')
const confirmMessage = ref('')
const confirmColor = ref('primary')
const confirmCallback = ref<() => void>(() => {})

// 加载数据
const loadData = async () => {
  loading.value = true
  try {
    const { data } = await getCoupons({
      page: page.value,
      per_page: perPage.value,
      status: filters.value.status || undefined,
      coupon_type: filters.value.coupon_type || undefined,
      scene: filters.value.scene || undefined,
    })
    coupons.value = data.data.coupons
    total.value = data.meta?.pagination?.total_count || 0
  } catch (error: any) {
    toast.error(error.response?.data?.message || '加载失败')
  } finally {
    loading.value = false
  }
}

// 监听分页变化
watch([page, perPage, filters], loadData, { immediate: true, deep: true })

// 格式化日期
const formatDate = (dateStr: string | null) => {
  if (!dateStr) return '-'
  return new Date(dateStr).toLocaleDateString('zh-CN')
}

// 确认操作
const showConfirm = (title: string, message: string, color: string, callback: () => void) => {
  confirmTitle.value = title
  confirmMessage.value = message
  confirmColor.value = color
  confirmCallback.value = callback
  confirmDialog.value = true
}

const confirmAction = async () => {
  confirmDialog.value = false
  await confirmCallback.value()
}

// 激活
const handleActivate = (coupon: Coupon) => {
  showConfirm('激活优惠券', `确定激活「${coupon.name}」吗？激活后用户可以领取。`, 'success', async () => {
    try {
      await activateCoupon(coupon.id)
      toast.success('优惠券已激活')
      loadData()
    } catch (error: any) {
      toast.error(error.response?.data?.message || '操作失败')
    }
  })
}

// 暂停
const handlePause = (coupon: Coupon) => {
  showConfirm('暂停优惠券', `确定暂停「${coupon.name}」吗？暂停后用户无法领取。`, 'warning', async () => {
    try {
      await pauseCoupon(coupon.id)
      toast.success('优惠券已暂停')
      loadData()
    } catch (error: any) {
      toast.error(error.response?.data?.message || '操作失败')
    }
  })
}

// 结束
const handleFinish = (coupon: Coupon) => {
  showConfirm('结束优惠券', `确定结束「${coupon.name}」吗？结束后无法恢复。`, 'error', async () => {
    try {
      await finishCoupon(coupon.id)
      toast.success('优惠券已结束')
      loadData()
    } catch (error: any) {
      toast.error(error.response?.data?.message || '操作失败')
    }
  })
}

// 删除
const handleDelete = (coupon: Coupon) => {
  showConfirm('删除优惠券', `确定删除「${coupon.name}」吗？此操作不可恢复。`, 'error', async () => {
    try {
      await deleteCoupon(coupon.id)
      toast.success('优惠券已删除')
      loadData()
    } catch (error: any) {
      toast.error(error.response?.data?.message || '操作失败')
    }
  })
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
