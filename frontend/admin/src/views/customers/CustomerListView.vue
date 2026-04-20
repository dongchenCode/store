<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>客户池</h1>
          <p>管理所有注册客户</p>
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
        style="max-width: 150px"
        @update:model-value="fetchCustomers"
      />
      <v-select
        v-model="hasOrdersFilter"
        :items="hasOrdersOptions"
        placeholder="是否有订单"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 150px"
        @update:model-value="fetchCustomers"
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
            <div class="font-weight-medium">{{ item.name }}</div>
            <div class="text-caption text-grey">{{ item.email }}</div>
          </div>
        </div>
      </template>

      <template #item.phone="{ item }">
        <span>{{ item.phone || '-' }}</span>
      </template>

      <template #item.orders_count="{ item }">
        <v-chip v-if="item.orders_count > 0" color="primary" size="small" variant="tonal">
          {{ item.orders_count }} 单
        </v-chip>
        <span v-else class="text-grey">-</span>
      </template>

      <template #item.status="{ item }">
        <v-chip :color="item.status === 'active' ? 'success' : 'grey'" size="small" variant="flat">
          <v-icon start size="12">{{ item.status === 'active' ? 'mdi-check-circle' : 'mdi-close-circle' }}</v-icon>
          {{ item.status === 'active' ? '正常' : '禁用' }}
        </v-chip>
      </template>

      <template #item.last_sign_in_at="{ item }">
        <span>{{ item.last_sign_in_at ? formatDate(item.last_sign_in_at) : '-' }}</span>
      </template>

      <template #item.created_at="{ item }">
        <span>{{ formatDate(item.created_at) }}</span>
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex flex-nowrap">
          <v-btn
            icon
            size="small"
            variant="text"
            @click.stop="viewCustomer(item)"
          >
            <v-icon size="18">mdi-eye</v-icon>
            <v-tooltip activator="parent" location="top">查看详情</v-tooltip>
          </v-btn>
          <v-btn
            icon
            size="small"
            variant="text"
            :color="item.status === 'active' ? 'warning' : 'success'"
            @click.stop="confirmToggleStatus(item)"
          >
            <v-icon size="18">{{ item.status === 'active' ? 'mdi-account-off' : 'mdi-account-check' }}</v-icon>
            <v-tooltip activator="parent" location="top">{{ item.status === 'active' ? '禁用' : '启用' }}</v-tooltip>
          </v-btn>
        </div>
      </template>

      <template #no-data>
        <div class="text-center py-8 text-grey">
          <v-icon size="48" class="mb-2">mdi-account-search</v-icon>
          <div>暂无客户数据</div>
        </div>
      </template>
    </v-data-table-server>

    <!-- 状态切换确认对话框 -->
    <v-dialog v-model="statusDialog" max-width="400">
      <v-card>
        <v-card-title>确认操作</v-card-title>
        <v-card-text>
          确定要{{ selectedCustomer?.status === 'active' ? '禁用' : '启用' }}客户「{{ selectedCustomer?.name }}」吗？
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="statusDialog = false">取消</v-btn>
          <v-btn
            :color="selectedCustomer?.status === 'active' ? 'warning' : 'success'"
            :loading="toggling"
            @click="handleToggleStatus"
          >
            确认
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { debounce } from 'lodash-es'
import customerApi, { type Customer } from '@/api/customers'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'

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
  { title: '状态', key: 'status', sortable: false, width: 100 },
  { title: '最近登录', key: 'last_sign_in_at', sortable: false, width: 160 },
  { title: '注册时间', key: 'created_at', sortable: false, width: 160 },
  { title: '操作', key: 'actions', sortable: false, width: 100 }
]

const statusOptions = [
  { title: '正常', value: 'active' },
  { title: '禁用', value: 'inactive' }
]

const hasOrdersOptions = [
  { title: '有订单', value: true },
  { title: '无订单', value: false }
]

const customers = ref<Customer[]>([])
const loading = ref(false)
const searchKeyword = ref('')
const statusFilter = ref<string | null>(null)
const hasOrdersFilter = ref<boolean | null>(null)
const currentPage = ref(1)
const perPage = ref(20)

const pagination = reactive({
  total_count: 0,
  total_pages: 0,
  per_page: 20
})

const statusDialog = ref(false)
const selectedCustomer = ref<Customer | null>(null)
const toggling = ref(false)

const fetchCustomers = async () => {
  loading.value = true
  try {
    const { data } = await customerApi.list({
      page: currentPage.value,
      per_page: perPage.value,
      keyword: searchKeyword.value || undefined,
      status: statusFilter.value || undefined,
      has_orders: hasOrdersFilter.value ?? undefined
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

const viewCustomer = (customer: Customer) => {
  router.push({ name: 'customer-detail', params: { userNo: customer.id } })
}

const confirmToggleStatus = (customer: Customer) => {
  selectedCustomer.value = customer
  statusDialog.value = true
}

const handleToggleStatus = async () => {
  if (!selectedCustomer.value) return

  toggling.value = true
  try {
    await customerApi.toggleStatus(selectedCustomer.value.id)
    toast.success('操作成功')
    statusDialog.value = false
    fetchCustomers()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    toggling.value = false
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
