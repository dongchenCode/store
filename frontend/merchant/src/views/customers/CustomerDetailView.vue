<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>客户详情</h1>
          <p>{{ customer?.name }} 的详细信息</p>
        </div>
        <v-btn variant="text" prepend-icon="mdi-arrow-left" :to="{ name: 'customers' }">
          返回列表
        </v-btn>
      </div>
    </div>

    <div v-if="loading" class="text-center py-12">
      <v-progress-circular indeterminate color="primary" size="48" />
      <div class="mt-4 text-grey">加载中...</div>
    </div>

    <template v-else-if="customer">
      <v-row>
        <!-- 左侧：客户信息 -->
        <v-col cols="12" md="4">
          <v-card class="mb-4">
            <v-card-title>客户信息</v-card-title>
            <v-card-text class="pt-0">
              <div class="text-center mb-4 pt-4">
                <v-avatar color="primary" size="72">
                  <v-img v-if="customer.image" :src="customer.image" />
                  <span v-else class="text-h4 text-white">{{ customer.name?.charAt(0) }}</span>
                </v-avatar>
                <div class="text-h6 mt-3">{{ customer.name }}</div>
              </div>

              <v-divider class="my-4" />

              <v-list density="compact" class="bg-transparent">
                <v-list-item>
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-email</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">{{ customer.email }}</v-list-item-title>
                </v-list-item>
                <v-list-item>
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-phone</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">{{ customer.phone || '-' }}</v-list-item-title>
                </v-list-item>
                <v-list-item>
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-cart</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">{{ customer.orders_count }} 个订单</v-list-item-title>
                </v-list-item>
                <v-list-item>
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-cash</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2 text-primary font-weight-medium">
                    累计消费 ¥{{ customer.total_amount.toFixed(2) }}
                  </v-list-item-title>
                </v-list-item>
                <v-list-item>
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-clock-outline</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">
                    最近下单: {{ customer.last_order_at ? formatDate(customer.last_order_at) : '-' }}
                  </v-list-item-title>
                </v-list-item>
                <v-list-item>
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-calendar</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">首次下单: {{ formatDate(customer.first_order_at || customer.created_at) }}</v-list-item-title>
                </v-list-item>
              </v-list>
            </v-card-text>
          </v-card>

          <!-- 收货地址 -->
          <v-card>
            <v-card-title class="d-flex align-center">
              收货地址
              <v-chip size="small" class="ml-2" variant="tonal">{{ customer.addresses?.length || 0 }}</v-chip>
            </v-card-title>
            <v-card-text class="pt-0">
              <v-list v-if="customer.addresses?.length" density="compact" class="bg-transparent">
                <v-list-item v-for="addr in customer.addresses" :key="addr.id" class="px-0 py-2">
                  <div class="d-flex align-center mb-1">
                    <span class="font-weight-medium text-body-2">{{ addr.name }}</span>
                    <span class="text-grey text-body-2 ml-3">{{ addr.phone }}</span>
                    <v-chip v-if="addr.is_default" size="x-small" color="warning" variant="flat" class="ml-2">默认</v-chip>
                  </div>
                  <div class="text-caption text-grey">{{ addr.full_address }}</div>
                </v-list-item>
              </v-list>
              <div v-else class="text-center py-6 text-grey">
                <v-icon size="32" class="mb-2">mdi-map-marker-off</v-icon>
                <div class="text-body-2">暂无收货地址</div>
              </div>
            </v-card-text>
          </v-card>
        </v-col>

        <!-- 右侧：订单记录和优惠券 -->
        <v-col cols="12" md="8">
          <!-- 订单记录 -->
          <v-card class="mb-4">
            <v-card-title class="d-flex align-center">
              <v-icon class="mr-2" color="primary">mdi-clipboard-list</v-icon>
              订单记录
              <v-chip size="small" color="primary" variant="tonal" class="ml-2">{{ orderPagination.total_count }}</v-chip>
            </v-card-title>
            <v-card-text class="pt-0">
              <v-data-table-server
                v-model:items-per-page="orderPerPage"
                v-model:page="orderCurrentPage"
                :headers="orderHeaders"
                :items="orders"
                :items-length="orderPagination.total_count"
                :loading="ordersLoading"
                density="comfortable"
                hover
                @update:options="fetchOrders"
              >
                <template #item.order_no="{ item }">
                  <router-link :to="{ name: 'order-detail', params: { orderNo: item.order_no } }" class="text-primary">
                    {{ item.order_no }}
                  </router-link>
                </template>

                <template #item.status="{ item }">
                  <v-chip :color="getStatusColor(item.status)" size="small" variant="tonal">
                    {{ item.status_text }}
                  </v-chip>
                </template>

                <template #item.total_amount="{ item }">
                  <span class="text-primary font-weight-medium">¥{{ Number(item.total_amount).toFixed(2) }}</span>
                </template>

                <template #item.created_at="{ item }">
                  {{ formatDate(item.created_at) }}
                </template>

                <template #no-data>
                  <div class="text-center py-8 text-grey">
                    <v-icon size="48" class="mb-2">mdi-clipboard-text-off</v-icon>
                    <div>暂无订单记录</div>
                  </div>
                </template>
              </v-data-table-server>
            </v-card-text>
          </v-card>

          <!-- 优惠券 -->
          <v-card>
            <v-card-title class="d-flex align-center justify-space-between">
              <div class="d-flex align-center">
                <v-icon class="mr-2" color="orange">mdi-ticket-percent</v-icon>
                优惠券
                <v-chip size="small" color="orange" variant="tonal" class="ml-2">{{ couponPagination.total_count }}</v-chip>
              </div>
              <v-btn-toggle v-model="couponStatusFilter" mandatory density="compact" color="primary" size="small">
                <v-btn value="">全部</v-btn>
                <v-btn value="unused">未使用</v-btn>
                <v-btn value="used">已使用</v-btn>
                <v-btn value="expired">已过期</v-btn>
              </v-btn-toggle>
            </v-card-title>
            <v-card-text class="pt-0">
              <v-data-table-server
                v-model:items-per-page="couponPerPage"
                v-model:page="couponCurrentPage"
                :headers="couponHeaders"
                :items="coupons"
                :items-length="couponPagination.total_count"
                :loading="couponsLoading"
                density="comfortable"
                hover
                @update:options="fetchCoupons"
              >
                <template #item.coupon="{ item }">
                  <div>
                    <div class="font-weight-medium">{{ item.coupon.name }}</div>
                    <div class="text-caption text-grey">{{ formatCouponValue(item.coupon) }}</div>
                  </div>
                </template>

                <template #item.status="{ item }">
                  <v-chip
                    :color="getCouponStatusColor(item.status)"
                    size="small"
                    variant="tonal"
                    :class="{ 'cursor-pointer': item.order }"
                    @click="item.order && $router.push({ name: 'order-detail', params: { orderNo: item.order.order_no } })"
                  >
                    {{ item.status_text }}
                  </v-chip>
                </template>

                <template #item.time="{ item }">
                  <div class="time-cell text-caption">
                    <span class="text-grey">有效:</span> {{ formatDate(item.valid_from).split(' ')[0] }} - {{ formatDate(item.valid_until).split(' ')[0] }}
                    <span class="mx-2 text-grey">|</span>
                    <span class="text-grey">领取:</span> {{ formatDate(item.created_at) }}
                  </div>
                </template>

                <template #no-data>
                  <div class="text-center py-8 text-grey">
                    <v-icon size="48" class="mb-2">mdi-ticket-off</v-icon>
                    <div>暂无优惠券</div>
                  </div>
                </template>
              </v-data-table-server>
            </v-card-text>
          </v-card>
        </v-col>
      </v-row>
    </template>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted, computed, watch } from 'vue'
import { useRoute } from 'vue-router'
import customerApi, { type MerchantCustomer, type CustomerOrder, type CustomerCoupon } from '@/api/customers'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'

const route = useRoute()
const toast = useToastStore()
const customerUserNo = computed(() => route.params.userNo as string)

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '客户池', to: { name: 'customers' } },
  { title: customer.value?.name || '客户详情', disabled: true }
])

const customer = ref<MerchantCustomer | null>(null)
const loading = ref(true)

// 订单相关
const orders = ref<CustomerOrder[]>([])
const ordersLoading = ref(false)
const orderCurrentPage = ref(1)
const orderPerPage = ref(5)
const orderPagination = reactive({
  total_count: 0,
  total_pages: 0,
  per_page: 5
})

const orderHeaders = [
  { title: '订单号', key: 'order_no', sortable: false },
  { title: '状态', key: 'status', sortable: false, width: 100 },
  { title: '商品数', key: 'items_count', sortable: false, width: 80 },
  { title: '金额', key: 'total_amount', sortable: false, width: 120 },
  { title: '下单时间', key: 'created_at', sortable: false, width: 160 }
]

// 优惠券相关
const coupons = ref<CustomerCoupon[]>([])
const couponsLoading = ref(false)
const couponCurrentPage = ref(1)
const couponPerPage = ref(10)
const couponStatusFilter = ref('')
const couponPagination = reactive({
  total_count: 0,
  total_pages: 0,
  per_page: 10
})

const couponHeaders = [
  { title: '优惠券', key: 'coupon', sortable: false },
  { title: '状态', key: 'status', sortable: false, width: 90 },
  { title: '时间', key: 'time', sortable: false }
]

const fetchCustomer = async () => {
  loading.value = true
  try {
    const { data } = await customerApi.get(customerUserNo.value)
    customer.value = data.data.customer
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const fetchOrders = async () => {
  ordersLoading.value = true
  try {
    const { data } = await customerApi.getOrders(customerUserNo.value, {
      page: orderCurrentPage.value,
      per_page: orderPerPage.value
    })
    orders.value = data.data.orders
    orderPagination.total_count = data.meta.pagination.total_count
    orderPagination.total_pages = data.meta.pagination.total_pages
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    ordersLoading.value = false
  }
}

const fetchCoupons = async () => {
  couponsLoading.value = true
  try {
    const { data } = await customerApi.getCoupons(customerUserNo.value, {
      page: couponCurrentPage.value,
      per_page: couponPerPage.value,
      status: couponStatusFilter.value || undefined
    })
    coupons.value = data.data.user_coupons
    couponPagination.total_count = data.meta.pagination.total_count
    couponPagination.total_pages = data.meta.pagination.total_pages
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    couponsLoading.value = false
  }
}

// 切换状态筛选时重新加载
watch(couponStatusFilter, () => {
  couponCurrentPage.value = 1
  fetchCoupons()
})

const getStatusColor = (status: string) => {
  const colors: Record<string, string> = {
    pending_payment: 'grey',
    paid: 'info',
    shipped: 'primary',
    completed: 'success',
    cancelled: 'error'
  }
  return colors[status] || 'grey'
}

const getCouponStatusColor = (status: string) => {
  const colors: Record<string, string> = {
    unused: 'success',
    used: 'grey',
    expired: 'error',
    locked: 'warning'
  }
  return colors[status] || 'grey'
}

const formatCouponValue = (coupon: CustomerCoupon['coupon']) => {
  switch (coupon.coupon_type) {
    case 'amount_off':
      return `满${coupon.min_amount || 0}减${coupon.discount_amount}`
    case 'percentage_off':
      return `${coupon.discount_rate}折${coupon.max_discount ? `，最多减${coupon.max_discount}` : ''}`
    case 'fixed_amount':
      return `立减${coupon.discount_amount}元`
    case 'shipping_free':
      return `免运费${coupon.min_amount ? `，满${coupon.min_amount}可用` : ''}`
    default:
      return ''
  }
}

const formatDate = (dateStr: string) => {
  if (!dateStr) return '-'
  return dateStr.slice(0, 10).replace(/-/g, '/') + ' ' + dateStr.slice(11, 16)
}

onMounted(() => {
  fetchCustomer()
  fetchOrders()
  fetchCoupons()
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

.cursor-pointer {
  cursor: pointer;
}

.time-cell {
  white-space: nowrap;
}
</style>
