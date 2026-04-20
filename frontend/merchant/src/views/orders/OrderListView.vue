<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>订单管理</h1>
          <p>查看和处理订单</p>
        </div>
        <div class="d-flex ga-2">
          <v-btn variant="outlined" @click="showImportDialog = true">
            <v-icon start>mdi-upload</v-icon>
            导入发货
          </v-btn>
          <v-btn color="primary" variant="outlined" @click="showExportDialog = true">
            <v-icon start>mdi-download</v-icon>
            导出订单
          </v-btn>
        </div>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="search"
        placeholder="搜索订单号..."
        prepend-inner-icon="mdi-magnify"
        hide-details
        clearable
        autocomplete="off"
        variant="outlined"
        rounded="lg"
        style="max-width: 280px"
        @update:model-value="debouncedSearch"
      />
      <v-select
        v-model="statusFilter"
        :items="statusOptions"
        placeholder="状态筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
        @update:model-value="fetchOrders"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchOrders">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="pagination.per_page"
      v-model:page="pagination.current_page"
      :headers="headers"
      :items="orders"
      :items-length="pagination.total_count"
      :loading="loading"
      @update:options="fetchOrders"
    >
      <template #item.order_no="{ item }">
        <div>
          <router-link :to="{ name: 'order-detail', params: { orderNo: item.order_no } }" class="text-primary font-weight-medium">
            {{ item.order_no }}
          </router-link>
          <div class="text-caption text-grey">{{ formatDate(item.created_at) }}</div>
        </div>
      </template>

      <template #item.items="{ item }">
        <div class="item-thumbnails">
          <template v-for="(img, idx) in (item.item_images || []).slice(0, 5)" :key="idx">
            <div v-if="img" class="thumb-item">
              <v-img :src="img" cover />
            </div>
            <div v-else class="thumb-item thumb-placeholder">
              <v-icon size="16" color="grey-lighten-1">mdi-image-off</v-icon>
            </div>
          </template>
          <div v-if="item.items_count > 5" class="thumb-item thumb-more">
            +{{ item.items_count - 5 }}
          </div>
        </div>
      </template>

      <template #item.user="{ item }">
        <div>
          <div class="font-weight-medium">{{ item.user.name }}</div>
          <div class="text-caption text-grey">{{ item.user.phone }}</div>
        </div>
      </template>

      <template #item.total_amount="{ item }">
        <span class="font-weight-medium text-primary">¥{{ Number(item.total_amount).toFixed(2) }}</span>
      </template>

      <template #item.status="{ item }">
        <div class="d-flex align-center ga-1">
          <v-chip :color="statusColor(item.status)" size="small" variant="tonal">
            {{ item.status_text }}
          </v-chip>
          <v-chip v-if="item.has_active_ticket" color="error" size="small" variant="flat" class="cursor-pointer" @click.stop="goTicket(item.active_ticket_no)">
            <v-icon start size="14">mdi-alert-circle</v-icon>
            售后中
          </v-chip>
        </div>
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex gap-1">
          <v-btn
            v-if="item.status === 'paid'"
            icon="mdi-truck-delivery"
            size="small"
            variant="text"
            color="primary"
            @click="openShipDialog(item)"
          >
            <v-icon>mdi-truck-delivery</v-icon>
            <v-tooltip activator="parent" location="top">发货</v-tooltip>
          </v-btn>
          <v-btn
            v-if="item.status === 'shipped'"
            icon="mdi-eraser"
            size="small"
            variant="text"
            color="warning"
            @click="handleClearShipping(item)"
          >
            <v-icon>mdi-eraser</v-icon>
            <v-tooltip activator="parent" location="top">清空发货信息</v-tooltip>
          </v-btn>
          <v-btn
            icon="mdi-eye"
            size="small"
            variant="text"
            :to="{ name: 'order-detail', params: { orderNo: item.order_no } }"
          >
            <v-icon>mdi-eye</v-icon>
            <v-tooltip activator="parent" location="top">查看详情</v-tooltip>
          </v-btn>
        </div>
      </template>
    </v-data-table-server>

    <!-- 对话框组件 -->
    <ShipDialog 
      v-model="showShipDialogVisible" 
      :order="currentOrder" 
      @success="fetchOrders" 
    />
    <!-- 清空发货信息确认对话框 -->
    <v-dialog v-model="showClearShippingDialog" max-width="400">
      <v-card>
        <v-card-title>确认清空发货信息</v-card-title>
        <v-card-text>
          <p>清空发货信息后，订单将变为“已支付”状态。</p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showClearShippingDialog = false">取消</v-btn>
          <v-btn color="warning" :loading="clearingShipping" @click="confirmClearShipping">确认清空</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
    <ExportDialog 
      v-model="showExportDialog" 
      :initial-status="statusFilter || ''"
      :initial-order-no="search || ''"
    />
    <ImportDialog 
      v-model="showImportDialog" 
      @success="fetchOrders" 
    />
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { debounce } from 'lodash-es'
import ordersApi, { type Order } from '@/api/orders'
import { useEnumsStore } from '@/stores/enums'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'
import ShipDialog from './components/ShipDialog.vue'
import ExportDialog from './components/ExportDialog.vue'
import ImportDialog from './components/ImportDialog.vue'

const enumsStore = useEnumsStore()
const toast = useToastStore()
const router = useRouter()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '订单管理', disabled: true }
]

// 列表状态
const loading = ref(false)
const orders = ref<Order[]>([])
const search = ref('')
const statusFilter = ref<string | null>(null)

const pagination = reactive({
  current_page: 1,
  per_page: 20,
  total_count: 0,
  total_pages: 0
})

const headers = [
  { title: '订单', key: 'order_no', sortable: false, width: 180 },
  { title: '商品', key: 'items', sortable: false, width: 180 },
  { title: '客户', key: 'user', sortable: false },
  { title: '金额', key: 'total_amount', sortable: false, align: 'end' },
  { title: '状态', key: 'status', sortable: false },
  { title: '操作', key: 'actions', sortable: false, width: 150 }
] as const

// 从 store 获取状态选项
const statusOptions = computed(() => enumsStore.orderStatusOptions)

// 获取订单列表
const fetchOrders = async () => {
  loading.value = true
  try {
    const { data } = await ordersApi.list({
      page: pagination.current_page,
      per_page: pagination.per_page,
      order_no: search.value || undefined,
      status: statusFilter.value || undefined
    })
    orders.value = data.data.orders
    Object.assign(pagination, data.meta.pagination)
  } finally {
    loading.value = false
  }
}

const debouncedSearch = debounce(() => {
  pagination.current_page = 1
  fetchOrders()
}, 300)

const statusColor = (status: string) => {
  const map: Record<string, string> = {
    pending_payment: 'warning',
    paid: 'info',
    shipped: 'primary',
    completed: 'success',
    cancelled: 'grey'
  }
  return map[status] || 'grey'
}

const formatDate = (date: string) => {
  if (!date) return '-'
  return date.slice(0, 10).replace(/-/g, '/') + ' ' + date.slice(11, 16)
}

// 对话框状态
const currentOrder = ref<Order | null>(null)
const showShipDialogVisible = ref(false)
const showClearShippingDialog = ref(false)
const clearingShipping = ref(false)
const showExportDialog = ref(false)
const showImportDialog = ref(false)

const openShipDialog = (order: Order) => {
  currentOrder.value = order
  showShipDialogVisible.value = true
}

const goTicket = (ticketNo?: string) => {
  if (ticketNo) {
    router.push({ name: 'after-sale-ticket-detail', params: { id: ticketNo } })
  }
}

const handleClearShipping = (order: Order) => {
  currentOrder.value = order
  showClearShippingDialog.value = true
}

const confirmClearShipping = async () => {
  if (!currentOrder.value) return
  clearingShipping.value = true
  try {
    await ordersApi.clearShipping(currentOrder.value.order_no)
    showClearShippingDialog.value = false
    toast.success('发货信息已清空')
    fetchOrders()
  } catch (error: any) {
    toast.error(error?.response?.data?.error || '清空发货信息失败')
  } finally {
    clearingShipping.value = false
  }
}

onMounted(() => {
  fetchOrders()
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
  font-size: 24px;
  font-weight: 500;
  margin: 0;
}

.page-header p {
  color: #666;
  margin: 4px 0 0 0;
}

.search-bar {
  display: flex;
  gap: 16px;
  margin-bottom: 16px;
  align-items: center;
}

.gap-1 {
  gap: 4px;
}

.item-thumbnails {
  display: flex;
  gap: 4px;
  align-items: center;
}

.thumb-item {
  width: 32px;
  height: 32px;
  border-radius: 4px;
  overflow: hidden;
  flex-shrink: 0;
}

.thumb-placeholder {
  background-color: #f5f5f5;
  display: flex;
  align-items: center;
  justify-content: center;
}

.thumb-more {
  background-color: #f0f0f0;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 11px;
  font-weight: 500;
  color: #666;
}
</style>
