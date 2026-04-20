<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>发放优惠券</h1>
          <p>向指定客户发放优惠券</p>
        </div>
        <v-btn variant="text" prepend-icon="mdi-arrow-left" :to="{ name: 'coupons' }">
          返回列表
        </v-btn>
      </div>
    </div>

    <v-row>
      <!-- 左侧：选择客户 -->
      <v-col cols="12" md="8">
        <v-card variant="outlined">
          <v-card-title class="d-flex align-center justify-space-between">
            <span>选择客户</span>
            <v-text-field
              v-model="searchKeyword"
              placeholder="搜索客户姓名/手机号"
              prepend-inner-icon="mdi-magnify"
              variant="outlined"
              density="compact"
              hide-details
              clearable
              style="max-width: 300px;"
              @update:model-value="onSearch"
            />
          </v-card-title>

          <v-divider />

          <v-data-table-server
            v-model="selectedCustomers"
            :headers="headers"
            :items="customers"
            :items-length="totalCount"
            :loading="loading"
            :page="page"
            :items-per-page="perPage"
            show-select
            item-value="id"
            return-object
            class="border-0 rounded-0"
            @update:options="onTableChange"
          >
            <template #item.user="{ item }">
              <div class="d-flex align-center py-2">
                <v-avatar size="36" color="grey-lighten-3" class="mr-3">
                  <v-img v-if="item.image" :src="item.image" />
                  <v-icon v-else size="20">mdi-account</v-icon>
                </v-avatar>
                <div>
                  <div class="font-weight-medium">{{ getDisplayName(item) }}</div>
                  <div class="text-caption text-grey">{{ item.phone }}</div>
                </div>
              </div>
            </template>

            <template #item.orders_count="{ item }">
              {{ item.orders_count }} 单
            </template>

            <template #item.total_amount="{ item }">
              ¥{{ item.total_amount?.toFixed(2) || '0.00' }}
            </template>

            <template #item.last_order_at="{ item }">
              {{ formatDate(item.last_order_at) }}
            </template>
          </v-data-table-server>
        </v-card>
      </v-col>

      <!-- 右侧：发放设置 -->
      <v-col cols="12" md="4">
        <!-- 已选优惠券 -->
        <v-card variant="outlined" class="mb-4">
          <v-card-title>发放的优惠券</v-card-title>
          <v-card-text>
            <div v-if="coupon" class="coupon-preview pa-3 rounded-lg">
              <div class="d-flex align-center">
                <div class="coupon-value text-h5 font-weight-bold text-primary mr-3">
                  {{ formatDiscount(coupon) }}
                </div>
                <div>
                  <div class="font-weight-medium">{{ coupon.name }}</div>
                  <div class="text-caption text-grey">{{ formatMinAmount(coupon) }}</div>
                </div>
              </div>
              <div class="text-caption text-grey mt-2">
                库存：{{ coupon.remaining_quantity ?? '不限' }} | 
                已发：{{ coupon.received_quantity }}
              </div>
            </div>
            <v-skeleton-loader v-else type="card" />
          </v-card-text>
        </v-card>

        <!-- 已选客户 -->
        <v-card variant="outlined" class="mb-4">
          <v-card-title>
            已选客户
            <v-chip size="small" color="primary" class="ml-2">
              {{ selectedCustomers.length }}
            </v-chip>
          </v-card-title>
          <v-card-text>
            <div v-if="selectedCustomers.length === 0" class="text-grey text-center py-4">
              请在左侧列表中选择客户
            </div>
            <div v-else class="selected-customers">
              <v-chip
                v-for="customer in selectedCustomers.slice(0, 10)"
                :key="customer.user_id"
                size="small"
                class="mr-1 mb-1"
                closable
                @click:close="removeCustomer(customer)"
              >
                {{ getDisplayName(customer) }}
              </v-chip>
              <v-chip v-if="selectedCustomers.length > 10" size="small" variant="tonal">
                +{{ selectedCustomers.length - 10 }} 更多
              </v-chip>
            </div>
          </v-card-text>
        </v-card>

        <!-- 发放选项 -->
        <v-card variant="outlined" class="mb-4">
          <v-card-title>发放选项</v-card-title>
          <v-card-text>
            <v-switch
              v-model="skipLimit"
              label="跳过每人限领检查"
              color="primary"
              hide-details
              density="compact"
            />
            <div class="text-caption text-grey mt-1">
              勾选后将忽略优惠券的每人限领数量限制
            </div>
          </v-card-text>
        </v-card>

        <!-- 发放按钮 -->
        <v-btn
          block
          color="primary"
          size="large"
          :loading="distributing"
          :disabled="selectedCustomers.length === 0"
          @click="handleDistribute"
        >
          <v-icon start>mdi-send</v-icon>
          发放给 {{ selectedCustomers.length }} 位客户
        </v-btn>
      </v-col>
    </v-row>

    <!-- 发放结果对话框 -->
    <v-dialog v-model="resultDialog" max-width="500" persistent>
      <v-card>
        <v-card-title>发放结果</v-card-title>
        <v-card-text>
          <div class="d-flex justify-center mb-4">
            <v-icon
              :color="distributeResult?.failed_count === 0 ? 'success' : 'warning'"
              size="64"
            >
              {{ distributeResult?.failed_count === 0 ? 'mdi-check-circle' : 'mdi-alert-circle' }}
            </v-icon>
          </div>
          <div class="text-center mb-4">
            <div class="text-h6">
              成功发放 {{ distributeResult?.success_count }} 张
            </div>
            <div v-if="distributeResult?.failed_count" class="text-error">
              失败 {{ distributeResult?.failed_count }} 张
            </div>
          </div>

          <!-- 失败详情 -->
          <v-expansion-panels v-if="distributeResult?.failed?.length">
            <v-expansion-panel title="查看失败详情">
              <v-expansion-panel-text>
                <v-list density="compact">
                  <v-list-item
                    v-for="item in distributeResult.failed"
                    :key="item.user_id"
                    :title="getCustomerName(item.user_id)"
                    :subtitle="item.error"
                  />
                </v-list>
              </v-expansion-panel-text>
            </v-expansion-panel>
          </v-expansion-panels>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="resultDialog = false">关闭</v-btn>
          <v-btn color="primary" @click="goBack">返回优惠券列表</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { debounce } from 'lodash-es'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'
import {
  getCoupon,
  distributeCoupon,
  formatDiscount,
  formatMinAmount,
  type Coupon,
  type DistributeResult,
} from '@/api/coupons'
import { customerApi, type MerchantCustomer } from '@/api/customers'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()

const couponId = Number(route.params.id)

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '优惠券管理', to: { name: 'coupons' } },
  { title: '发放优惠券', disabled: true },
]

// 优惠券
const coupon = ref<Coupon | null>(null)

// 客户列表
const customers = ref<MerchantCustomer[]>([])
const totalCount = ref(0)
const loading = ref(false)
const page = ref(1)
const perPage = ref(20)
const searchKeyword = ref('')

// 选中的客户
const selectedCustomers = ref<MerchantCustomer[]>([])

// 发放选项
const skipLimit = ref(false)
const distributing = ref(false)

// 结果对话框
const resultDialog = ref(false)
const distributeResult = ref<DistributeResult | null>(null)

const headers = [
  { title: '客户', key: 'user', sortable: false },
  { title: '订单数', key: 'orders_count', align: 'center' as const },
  { title: '消费总额', key: 'total_amount', align: 'end' as const },
  { title: '最近下单', key: 'last_order_at', align: 'center' as const },
]

// 加载优惠券
const loadCoupon = async () => {
  try {
    const { data } = await getCoupon(couponId)
    coupon.value = data.data.coupon
  } catch (error: any) {
    toast.error(error.response?.data?.message || '加载优惠券失败')
    router.back()
  }
}

// 加载客户列表
const loadCustomers = async () => {
  loading.value = true
  try {
    const { data } = await customerApi.list({
      page: page.value,
      per_page: perPage.value,
      keyword: searchKeyword.value || undefined,
    })
    customers.value = data.data.customers
    totalCount.value = data.meta.pagination?.total_count || 0
  } catch (error: any) {
    toast.error(error.response?.data?.message || '加载客户列表失败')
  } finally {
    loading.value = false
  }
}

// 表格变化
const onTableChange = (options: { page: number; itemsPerPage: number }) => {
  page.value = options.page
  perPage.value = options.itemsPerPage
  loadCustomers()
}

// 搜索
const onSearch = debounce(() => {
  page.value = 1
  loadCustomers()
}, 300)

// 移除已选客户
const removeCustomer = (customer: MerchantCustomer) => {
  selectedCustomers.value = selectedCustomers.value.filter(
    c => c.user_id !== customer.user_id
  )
}

// 获取客户显示名称（优先级：nickname > name > phone > id）
const getDisplayName = (customer: MerchantCustomer) => {
  return customer.nickname || customer.name || customer.phone || `用户${customer.id}`
}

// 获取客户名称（用于发放结果）
const getCustomerName = (userId: string | number) => {
  const customer = selectedCustomers.value.find(c => c.id === String(userId) || c.user_id === Number(userId))
  if (customer) return getDisplayName(customer)
  return `用户${userId}`
}

// 发放优惠券
const handleDistribute = async () => {
  if (selectedCustomers.value.length === 0) return

  distributing.value = true
  try {
    const userIds = selectedCustomers.value.map(c => c.user_id || Number(c.id)) as number[]
    const { data } = await distributeCoupon(couponId, userIds, skipLimit.value)
    
    distributeResult.value = data.data
    resultDialog.value = true
    
    // 刷新优惠券信息
    await loadCoupon()
    
    // 清空选择
    selectedCustomers.value = []
  } catch (error: any) {
    toast.error(error.response?.data?.message || '发放失败')
  } finally {
    distributing.value = false
  }
}

// 返回列表
const goBack = () => {
  resultDialog.value = false
  router.push({ name: 'coupons' })
}

// 格式化日期
const formatDate = (dateStr: string | null) => {
  if (!dateStr) return '-'
  return new Date(dateStr).toLocaleDateString('zh-CN')
}

onMounted(() => {
  loadCoupon()
  loadCustomers()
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

.coupon-preview {
  background: linear-gradient(135deg, #fff5f5 0%, #fff 100%);
  border: 1px dashed #ffcdd2;
}

.selected-customers {
  max-height: 200px;
  overflow-y: auto;
}
</style>
