<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>售后工单</h1>
          <p>查看和处理所有商户的售后工单</p>
        </div>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="search"
        placeholder="搜索工单号/订单号..."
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
        @update:model-value="fetchTickets"
      />
      <v-select
        v-model="requestTypeFilter"
        :items="requestTypeOptions"
        placeholder="诉求类型"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
        @update:model-value="fetchTickets"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchTickets">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="pagination.per_page"
      v-model:page="pagination.current_page"
      :headers="headers"
      :items="tickets"
      :items-length="pagination.total_count"
      :loading="loading"
      @update:options="fetchTickets"
    >
      <template #item.ticket_no="{ item }">
        <router-link :to="{ name: 'after-sale-ticket-detail', params: { id: item.ticket_no } }" class="text-primary">
          {{ item.ticket_no }}
        </router-link>
      </template>

      <template #item.order="{ item }">
        <router-link :to="{ name: 'order-detail', params: { orderNo: item.order.order_no } }" class="text-primary">
          {{ item.order.order_no }}
        </router-link>
      </template>

      <template #item.merchant="{ item }">
        <router-link :to="{ name: 'merchant-detail', params: { id: item.merchant.id } }" class="text-primary">
          {{ item.merchant.name }}
        </router-link>
      </template>

      <template #item.user="{ item }">
        <div>
          <div class="font-weight-medium">{{ item.user.name }}</div>
          <div class="text-caption text-grey">{{ item.user.phone }}</div>
        </div>
      </template>

      <template #item.request_type="{ item }">
        <v-chip size="small" variant="tonal">
          {{ item.request_type_text }}
        </v-chip>
      </template>

      <template #item.status="{ item }">
        <v-chip :color="enumsStore.getTicketStatusColor(item.status)" size="small" variant="tonal">
          {{ item.status_text }}
        </v-chip>
      </template>

      <template #item.refund_amount="{ item }">
        <span v-if="item.refund_amount" class="font-weight-medium text-error">
          ¥{{ Number(item.refund_amount).toFixed(2) }}
        </span>
        <span v-else class="text-grey">-</span>
      </template>

      <template #item.created_at="{ item }">
        {{ formatDate(item.created_at) }}
      </template>

      <template #item.actions="{ item }">
        <v-btn
          icon="mdi-eye"
          size="small"
          variant="text"
          :to="{ name: 'after-sale-ticket-detail', params: { id: item.ticket_no } }"
        >
          <v-icon>mdi-eye</v-icon>
          <v-tooltip activator="parent" location="top">查看详情</v-tooltip>
        </v-btn>
      </template>
    </v-data-table-server>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useDebounceFn } from '@vueuse/core'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { getAfterSaleTickets, type AfterSaleTicket } from '@/api/afterSaleTickets'
import { useEnumsStore } from '@/stores/enums'

const enumsStore = useEnumsStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '售后工单', disabled: true }
]

const loading = ref(false)
const tickets = ref<AfterSaleTicket[]>([])
const search = ref('')
const statusFilter = ref<string | null>(null)
const requestTypeFilter = ref<string | null>(null)

const pagination = ref({
  current_page: 1,
  per_page: 20,
  total_count: 0,
  total_pages: 0
})

const headers: any[] = [
  { title: '工单号', key: 'ticket_no', sortable: false },
  { title: '订单号', key: 'order', sortable: false },
  { title: '商户', key: 'merchant', sortable: false },
  { title: '客户', key: 'user', sortable: false },
  { title: '诉求类型', key: 'request_type', sortable: false },
  { title: '状态', key: 'status', sortable: false },
  { title: '退款金额', key: 'refund_amount', sortable: false },
  { title: '创建时间', key: 'created_at', sortable: false },
  { title: '操作', key: 'actions', sortable: false, align: 'center' }
]

const statusOptions = computed(() => [
  { value: null, title: '全部状态' },
  ...enumsStore.ticketStatusOptions
])

const requestTypeOptions = computed(() => [
  { value: null, title: '全部类型' },
  ...enumsStore.ticketRequestTypeOptions
])

async function fetchTickets() {
  loading.value = true
  try {
    const params: Record<string, any> = {
      page: pagination.value.current_page,
      per_page: pagination.value.per_page
    }

    if (search.value) {
      if (search.value.startsWith('AS')) {
        params.ticket_no = search.value
      } else {
        params.order_no = search.value
      }
    }

    if (statusFilter.value) {
      params.status = statusFilter.value
    }

    if (requestTypeFilter.value) {
      params.request_type = requestTypeFilter.value
    }

    const { data } = await getAfterSaleTickets(params)
    tickets.value = data.data.tickets
    pagination.value = {
      ...pagination.value,
      ...data.meta.pagination
    }
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const debouncedSearch = useDebounceFn(() => {
  pagination.value.current_page = 1
  fetchTickets()
}, 300)

function formatDate(date: string) {
  if (!date) return '-'
  return date.slice(0, 10).replace(/-/g, '/') + ' ' + date.slice(11, 16)
}

onMounted(() => {
  fetchTickets()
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
  margin-bottom: 4px;
}

.page-header p {
  color: #666;
  font-size: 14px;
  margin: 0;
}

.search-bar {
  display: flex;
  gap: 12px;
  margin-bottom: 16px;
  align-items: center;
}
</style>
