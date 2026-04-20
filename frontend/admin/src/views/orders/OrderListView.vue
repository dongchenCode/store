<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>订单管理</h1>
          <p>查看所有订单信息</p>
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
        style="max-width: 280px"
        @update:model-value="debouncedSearch"
      />
      <v-select
        v-model="statusFilter"
        :items="statusOptions"
        placeholder="状态筛选"
        hide-details
        clearable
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

      <template #item.merchant="{ item }">
        {{ item.merchant.name }}
      </template>

      <template #item.total_amount="{ item }">
        <span class="font-weight-medium text-primary">¥{{ Number(item.total_amount).toFixed(2) }}</span>
      </template>

      <template #item.status="{ item }">
        <v-chip :color="statusColor(item.status)" size="small" variant="tonal">
          {{ item.status_text }}
        </v-chip>
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex gap-1">
          <!-- 发货按钮 - 已支付状态 -->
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
          <!-- 清空发货信息按钮 - 已发货状态 -->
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
          <!-- 确认收货按钮 - 已发货状态 -->
          <v-btn
            v-if="item.status === 'shipped'"
            icon="mdi-package-variant-closed-check"
            size="small"
            variant="text"
            color="info"
            @click="handleReceive(item)"
          >
            <v-icon>mdi-package-variant-closed-check</v-icon>
            <v-tooltip activator="parent" location="top">确认收货</v-tooltip>
          </v-btn>
          <!-- 完成订单按钮 - 已收货状态 -->
          <v-btn
            v-if="item.status === 'received'"
            icon="mdi-check-circle"
            size="small"
            variant="text"
            color="success"
            @click="handleComplete(item)"
          >
            <v-icon>mdi-check-circle</v-icon>
            <v-tooltip activator="parent" location="top">完成订单</v-tooltip>
          </v-btn>
          <!-- 取消订单按钮 - 待支付/已支付状态 -->
          <v-btn
            v-if="item.status === 'pending_payment' || item.status === 'paid'"
            icon="mdi-close-circle"
            size="small"
            variant="text"
            color="error"
            @click="handleCancel(item)"
          >
            <v-icon>mdi-close-circle</v-icon>
            <v-tooltip activator="parent" location="top">取消订单</v-tooltip>
          </v-btn>
          <!-- 查看详情按钮 -->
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

    <!-- 发货对话框 -->
    <v-dialog v-model="showShipDialog" max-width="500">
      <v-card>
        <v-card-title>发货</v-card-title>
        <v-card-text>
          <v-alert v-if="shipError" type="error" class="mb-4" closable @click:close="shipError = ''">
            {{ shipError }}
          </v-alert>
          <v-select
            v-model="shipForm.shipping_type"
            :items="shippingTypeOptions"
            label="发货类型"
            class="mb-4"
          />
          <template v-if="shipForm.shipping_type === 'physical'">
            <v-autocomplete
              v-model="shipForm.shipping_company"
              :items="allCompanies"
              item-title="name"
              item-value="code"
              label="物流公司"
              placeholder="搜索或选择物流公司"
              :rules="[v => !!v || '请选择物流公司']"
              no-data-text="无匹配结果"
              clearable
              class="mb-4"
            >
              <template #selection="{ item }">
                {{ item.raw.name }}
              </template>
            </v-autocomplete>
            <v-text-field
              v-model="shipForm.shipping_no"
              label="物流单号"
              placeholder="请输入物流单号"
              :rules="[v => !!v || '请填写物流单号']"
              :loading="detectingCompany"
              @update:model-value="handleTrackingNoChange"
            />
            <div v-if="detectedCompanies.length > 0" class="mt-2 mb-2">
              <div class="text-caption text-grey mb-1">识别结果，点击选择：</div>
              <div class="d-flex flex-wrap ga-2">
                <v-chip
                  v-for="company in detectedCompanies"
                  :key="company.code"
                  :color="shipForm.shipping_company === company.code ? 'primary' : 'default'"
                  :variant="shipForm.shipping_company === company.code ? 'elevated' : 'tonal'"
                  size="small"
                  style="cursor: pointer"
                  @click="shipForm.shipping_company = company.code"
                >
                  {{ company.name }}
                </v-chip>
              </div>
            </div>
            <div v-else-if="detectHint" class="text-caption text-grey mt-1">{{ detectHint }}</div>
            <v-textarea
              v-model="shipForm.remark"
              label="备注"
              placeholder="包裹备注（可选）"
              rows="2"
              class="mt-4"
            />
          </template>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showShipDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="shipping" :disabled="!canShip" @click="handleShip">确认发货</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 清空发货信息确认对话框 -->
    <v-dialog v-model="showClearShippingDialog" max-width="400">
      <v-card>
        <v-card-title>确认清空发货信息</v-card-title>
        <v-card-text>
          <v-alert v-if="clearShippingError" type="error" class="mb-4" closable @click:close="clearShippingError = ''">
            {{ clearShippingError }}
          </v-alert>
          <p>清空发货信息后，订单将变为“已支付”状态。</p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showClearShippingDialog = false">取消</v-btn>
          <v-btn color="warning" :loading="clearingShipping" @click="confirmClearShipping">确认清空</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
    <!-- 确认收货对话框 -->
    <v-dialog v-model="showReceiveDialog" max-width="400">
      <v-card>
        <v-card-title>确认收货</v-card-title>
        <v-card-text>
          <v-alert v-if="receiveError" type="error" class="mb-4" closable @click:close="receiveError = ''">
            {{ receiveError }}
          </v-alert>
          <p>确认将订单 <strong>{{ currentOrder?.order_no }}</strong> 标记为已收货？</p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showReceiveDialog = false">取消</v-btn>
          <v-btn color="info" :loading="receiving" @click="confirmReceive">确认收货</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 完成订单对话框 -->
    <v-dialog v-model="showCompleteDialog" max-width="400">
      <v-card>
        <v-card-title>完成订单</v-card-title>
        <v-card-text>
          <v-alert v-if="completeError" type="error" class="mb-4" closable @click:close="completeError = ''">
            {{ completeError }}
          </v-alert>
          <p>确认完成订单 <strong>{{ currentOrder?.order_no }}</strong>？</p>
          <p class="text-caption text-grey mt-2">订单完成后，相关分佣将自动结算到分销商账户。</p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showCompleteDialog = false">取消</v-btn>
          <v-btn color="success" :loading="completing" @click="confirmComplete">确认完成</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 取消订单对话框 -->
    <v-dialog v-model="showCancelDialog" max-width="400">
      <v-card>
        <v-card-title>取消订单</v-card-title>
        <v-card-text>
          <v-alert v-if="cancelError" type="error" class="mb-4" closable @click:close="cancelError = ''">
            {{ cancelError }}
          </v-alert>
          <p>确认取消订单 <strong>{{ currentOrder?.order_no }}</strong>？</p>
          <p class="text-caption text-error mt-2">取消后，相关分佣记录也将被取消。</p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showCancelDialog = false">取消</v-btn>
          <v-btn color="error" :loading="cancelling" @click="confirmCancel">确认取消</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>  </div>
</template>

<script setup lang="ts">
import { ref, reactive, computed, onMounted } from 'vue'
import { debounce } from 'lodash-es'
import ordersApi, { type Order } from '@/api/orders'
import expressCompaniesApi, { type ExpressCompany } from '@/api/expressCompanies'
import { extractErrorMessage } from '@/api'
import { useToastStore } from '@/stores/toast'
import { useEnumsStore } from '@/stores/enums'
import Breadcrumb from '@/components/Breadcrumb.vue'

const toast = useToastStore()
const enumsStore = useEnumsStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '订单管理', disabled: true }
]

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
  { title: '商户', key: 'merchant', sortable: false },
  { title: '金额', key: 'total_amount', sortable: false, align: 'end' },
  { title: '状态', key: 'status', sortable: false },
  { title: '操作', key: 'actions', sortable: false, width: 180 }
] as const

// 从 store 获取状态选项
const statusOptions = computed(() => enumsStore.orderStatusOptions)

// 从 store 获取发货类型选项
const shippingTypeOptions = computed(() => enumsStore.orderShippingTypeOptions)

// 发货相关
const showShipDialog = ref(false)
const shipping = ref(false)
const shipError = ref('')
const currentOrder = ref<Order | null>(null)
const allCompanies = ref<ExpressCompany[]>([])
const detectedCompanies = ref<ExpressCompany[]>([])
const detectingCompany = ref(false)
const detectHint = ref('')
const shipForm = reactive({
  shipping_type: 'physical' as 'physical' | 'virtual',
  shipping_company: '',
  shipping_no: '',
  remark: ''
})

const canShip = computed(() => {
  if (shipForm.shipping_type === 'physical') {
    return !!shipForm.shipping_company && !!shipForm.shipping_no
  }
  return true
})

// 加载快递公司列表
const fetchCompanies = async () => {
  try {
    const { data } = await expressCompaniesApi.list({ per_page: 5000 })
    allCompanies.value = data.data.express_companies
  } catch {
    // 静默失败
  }
}

// 自动识别快递公司（防抖）
const detectCompany = debounce(async (trackingNo: string) => {
  if (!trackingNo || trackingNo.trim().length < 5) {
    detectedCompanies.value = []
    detectHint.value = ''
    return
  }
  detectingCompany.value = true
  try {
    const { data } = await expressCompaniesApi.detect(trackingNo.trim())
    detectedCompanies.value = data.data.companies || []
    if (detectedCompanies.value.length === 0) {
      detectHint.value = '未识别到快递公司，请手动选择'
    } else if (detectedCompanies.value.length === 1 && !shipForm.shipping_company) {
      shipForm.shipping_company = detectedCompanies.value[0].code
      detectHint.value = ''
    } else {
      detectHint.value = ''
    }
  } catch {
    detectedCompanies.value = []
    detectHint.value = ''
  } finally {
    detectingCompany.value = false
  }
}, 500)

const handleTrackingNoChange = (value: string) => {
  detectCompany(value)
}

const openShipDialog = (order: Order) => {
  currentOrder.value = order
  shipForm.shipping_type = 'physical'
  shipForm.shipping_company = ''
  shipForm.shipping_no = ''
  shipForm.remark = ''
  shipError.value = ''
  detectedCompanies.value = []
  detectHint.value = ''
  showShipDialog.value = true
}

const handleShip = async () => {
  if (!currentOrder.value) return
  shipping.value = true
  shipError.value = ''
  try {
    await ordersApi.ship(currentOrder.value.order_no, shipForm)
    showShipDialog.value = false
    toast.success('发货成功')
    fetchOrders()
  } catch (error) {
    shipError.value = extractErrorMessage(error, '发货失败')
  } finally {
    shipping.value = false
  }
}

// 确认收货
const showReceiveDialog = ref(false)
const receiving = ref(false)
const receiveError = ref('')

const handleReceive = (order: Order) => {
  currentOrder.value = order
  receiveError.value = ''
  showReceiveDialog.value = true
}

const confirmReceive = async () => {
  if (!currentOrder.value) return
  receiving.value = true
  receiveError.value = ''
  try {
    await ordersApi.receive(currentOrder.value.order_no)
    showReceiveDialog.value = false
    toast.success('确认收货成功')
    fetchOrders()
  } catch (error) {
    receiveError.value = extractErrorMessage(error, '确认收货失败')
  } finally {
    receiving.value = false
  }
}

// 完成订单
const showCompleteDialog = ref(false)
const completing = ref(false)
const completeError = ref('')

const handleComplete = (order: Order) => {
  currentOrder.value = order
  completeError.value = ''
  showCompleteDialog.value = true
}

const confirmComplete = async () => {
  if (!currentOrder.value) return
  completing.value = true
  completeError.value = ''
  try {
    await ordersApi.complete(currentOrder.value.order_no)
    showCompleteDialog.value = false
    toast.success('订单已完成')
    fetchOrders()
  } catch (error) {
    completeError.value = extractErrorMessage(error, '完成订单失败')
  } finally {
    completing.value = false
  }
}

// 取消订单
const showCancelDialog = ref(false)
const cancelling = ref(false)
const cancelError = ref('')

const handleCancel = (order: Order) => {
  currentOrder.value = order
  cancelError.value = ''
  showCancelDialog.value = true
}

const confirmCancel = async () => {
  if (!currentOrder.value) return
  cancelling.value = true
  cancelError.value = ''
  try {
    await ordersApi.cancel(currentOrder.value.order_no)
    showCancelDialog.value = false
    toast.success('订单已取消')
    fetchOrders()
  } catch (error) {
    cancelError.value = extractErrorMessage(error, '取消订单失败')
  } finally {
    cancelling.value = false
  }
}

// 清空发货信息
const showClearShippingDialog = ref(false)
const clearingShipping = ref(false)
const clearShippingError = ref('')

const handleClearShipping = (order: Order) => {
  currentOrder.value = order
  clearShippingError.value = ''
  showClearShippingDialog.value = true
}

const confirmClearShipping = async () => {
  if (!currentOrder.value) return
  clearingShipping.value = true
  clearShippingError.value = ''
  try {
    await ordersApi.clearShipping(currentOrder.value.order_no)
    showClearShippingDialog.value = false
    toast.success('发货信息已清空')
    fetchOrders()
  } catch (error) {
    clearShippingError.value = extractErrorMessage(error, '清空发货信息失败')
  } finally {
    clearingShipping.value = false
  }
}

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

onMounted(() => {
  fetchOrders()
  fetchCompanies()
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
