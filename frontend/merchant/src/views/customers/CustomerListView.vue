<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>客户池</h1>
          <p>查看与您有交易记录的客户</p>
        </div>
        <v-chip color="primary" variant="tonal" size="large">
          <v-icon start>mdi-account-group</v-icon>
          共 {{ pagination.total_count }} 位客户
        </v-chip>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="searchKeyword"
        placeholder="搜索客户（姓名/邮箱/手机号）"
        prepend-inner-icon="mdi-magnify"
        hide-details
        clearable
        autocomplete="off"
        variant="outlined"
        rounded="lg"
        style="max-width: 300px"
        @update:model-value="debouncedSearch"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchCustomers">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="perPage"
      v-model:page="currentPage"
      :headers="headers"
      :items="customers"
      :items-length="pagination.total_count"
      :loading="loading"
      hover
      @update:options="fetchCustomers"
      @click:row="(_e, { item }) => viewCustomer(item)"
    >
      <template #item.name="{ item }">
        <div class="d-flex align-center py-2">
          <v-avatar color="primary" size="40" class="mr-3">
            <v-img v-if="item.image" :src="item.image" />
            <span v-else class="text-white text-body-2">{{ item.name?.charAt(0) }}</span>
          </v-avatar>
          <div>
            <div class="d-flex align-center">
              <v-chip v-if="item.is_distributor" size="x-small" color="primary" variant="tonal" class="mr-2">
                分销商
              </v-chip>
              <span class="font-weight-medium">{{ item.name }}</span>
            </div>
            <div class="text-caption text-grey">{{ item.email }}</div>
          </div>
        </div>
      </template>

      <template #item.phone="{ item }">
        <span>{{ item.phone || '-' }}</span>
      </template>

      <template #item.orders_count="{ item }">
        <v-chip color="primary" size="small" variant="tonal">
          {{ item.orders_count }} 单
        </v-chip>
      </template>

      <template #item.total_amount="{ item }">
        <span class="text-primary font-weight-medium">¥{{ Number(item.total_amount).toFixed(2) }}</span>
      </template>

      <template #item.last_order_at="{ item }">
        <span>{{ item.last_order_at ? formatDate(item.last_order_at) : '-' }}</span>
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex flex-nowrap">
          <v-btn
            v-if="!item.is_distributor"
            icon
            size="small"
            variant="text"
            color="success"
            @click.stop="upgradeToDistributor(item)"
          >
            <v-icon size="18">mdi-account-arrow-up</v-icon>
            <v-tooltip activator="parent" location="top">升级为分销商</v-tooltip>
          </v-btn>
          <v-btn
            icon
            size="small"
            variant="text"
            @click.stop="viewCustomer(item)"
          >
            <v-icon size="18">mdi-eye</v-icon>
            <v-tooltip activator="parent" location="top">查看详情</v-tooltip>
          </v-btn>
        </div>
      </template>

      <template #no-data>
        <div class="text-center py-8 text-grey">
          <v-icon size="48" class="mb-2">mdi-account-search</v-icon>
          <div>暂无客户数据</div>
          <div class="text-caption mt-2">客户在您的店铺下单后将自动出现在这里</div>
        </div>
      </template>
    </v-data-table-server>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { debounce } from 'lodash-es'
import customerApi, { type MerchantCustomer } from '@/api/customers'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'

const router = useRouter()
const toast = useToastStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '客户池', disabled: true }
]

const headers = [
  { title: '客户', key: 'name', sortable: false },
  { title: '手机号', key: 'phone', sortable: false, width: 140 },
  { title: '订单数', key: 'orders_count', sortable: false, width: 100 },
  { title: '消费金额', key: 'total_amount', sortable: false, width: 120 },
  { title: '最近下单', key: 'last_order_at', sortable: false, width: 160 },
  { title: '操作', key: 'actions', sortable: false, width: 100 }
]

const customers = ref<MerchantCustomer[]>([])
const loading = ref(false)
const searchKeyword = ref('')
const currentPage = ref(1)
const perPage = ref(20)

const pagination = reactive({
  total_count: 0,
  total_pages: 0,
  per_page: 20
})

const fetchCustomers = async () => {
  loading.value = true
  try {
    const { data } = await customerApi.list({
      page: currentPage.value,
      per_page: perPage.value,
      keyword: searchKeyword.value || undefined
    })
    customers.value = data.data.customers
    pagination.total_count = data.meta.pagination.total_count
    pagination.total_pages = data.meta.pagination.total_pages
    pagination.per_page = data.meta.pagination.per_page
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const debouncedSearch = debounce(() => {
  currentPage.value = 1
  fetchCustomers()
}, 300)

const viewCustomer = (customer: MerchantCustomer) => {
  router.push({ name: 'customer-detail', params: { userNo: customer.id } })
}

const upgradeToDistributor = async (customer: MerchantCustomer) => {
  try {
    const { data } = await customerApi.upgradeToDistributor(customer.id)
    if (data.success) {
      toast.success(data.message || '升级成功')
      fetchCustomers()
    }
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const formatDate = (dateStr: string) => {
  if (!dateStr) return '-'
  return dateStr.slice(0, 10).replace(/-/g, '/') + ' ' + dateStr.slice(11, 16)
}

onMounted(() => {
  fetchCustomers()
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

.search-bar {
  display: flex;
  gap: 12px;
  align-items: center;
  margin-bottom: 16px;
  flex-wrap: wrap;
}
</style>
