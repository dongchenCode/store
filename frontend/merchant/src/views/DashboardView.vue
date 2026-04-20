<template>
  <div class="page-container">
    <div class="page-header">
      <h1>控制台</h1>
      <p>欢迎回来，{{ authStore.user?.name }}</p>
    </div>

    <v-row>
      <!-- 左侧：统计卡片 + 最近商品 -->
      <v-col cols="12" lg="8">
        <!-- 统计卡片 -->
        <v-row class="mb-4">
          <v-col cols="12" sm="6" md="4">
            <v-card class="pa-4 cursor-pointer" @click="$router.push('/products')">
              <div class="d-flex align-center justify-space-between">
                <div>
                  <div class="text-body-2 text-grey mb-1">商品总数</div>
                  <div class="text-h4 font-weight-bold">{{ stats.total_products }}</div>
                </div>
                <v-avatar color="primary" size="48">
                  <v-icon color="white">mdi-package-variant-closed</v-icon>
                </v-avatar>
              </div>
            </v-card>
          </v-col>

          <v-col cols="12" sm="6" md="4">
            <v-card class="pa-4 cursor-pointer" @click="$router.push('/products')">
              <div class="d-flex align-center justify-space-between">
                <div>
                  <div class="text-body-2 text-grey mb-1">已上架</div>
                  <div class="text-h4 font-weight-bold">{{ stats.active_products }}</div>
                </div>
                <v-avatar color="success" size="48">
                  <v-icon color="white">mdi-check-circle</v-icon>
                </v-avatar>
              </div>
            </v-card>
          </v-col>

          <v-col cols="12" sm="6" md="4">
            <v-card class="pa-4 cursor-pointer" @click="$router.push('/orders?status=paid')">
              <div class="d-flex align-center justify-space-between">
                <div>
                  <div class="text-body-2 text-grey mb-1">待发货</div>
                  <div class="text-h4 font-weight-bold">{{ stats.pending_shipment_orders }}</div>
                </div>
                <v-avatar color="warning" size="48">
                  <v-icon color="white">mdi-truck-delivery-outline</v-icon>
                </v-avatar>
              </div>
            </v-card>
          </v-col>

          <v-col cols="12" sm="6" md="4">
            <v-card class="pa-4 cursor-pointer" @click="$router.push('/customers')">
              <div class="d-flex align-center justify-space-between">
                <div>
                  <div class="text-body-2 text-grey mb-1">客户数</div>
                  <div class="text-h4 font-weight-bold">{{ stats.total_customers }}</div>
                </div>
                <v-avatar color="purple" size="48">
                  <v-icon color="white">mdi-account-group</v-icon>
                </v-avatar>
              </div>
            </v-card>
          </v-col>

          <v-col cols="12" sm="6" md="4">
            <v-card class="pa-4 cursor-pointer" @click="$router.push('/orders')">
              <div class="d-flex align-center justify-space-between">
                <div>
                  <div class="text-body-2 text-grey mb-1">订单数</div>
                  <div class="text-h4 font-weight-bold">{{ stats.total_orders }}</div>
                </div>
                <v-avatar color="teal" size="48">
                  <v-icon color="white">mdi-clipboard-list</v-icon>
                </v-avatar>
              </div>
            </v-card>
          </v-col>

          <v-col cols="12" sm="6" md="4">
            <v-card class="pa-4 cursor-pointer" @click="$router.push('/after-sale-tickets')">
              <div class="d-flex align-center justify-space-between">
                <div>
                  <div class="text-body-2 text-grey mb-1">工单数</div>
                  <div class="text-h4 font-weight-bold">{{ stats.total_tickets }}</div>
                </div>
                <v-avatar color="warning" size="48">
                  <v-icon color="white">mdi-ticket-confirmation</v-icon>
                </v-avatar>
              </div>
            </v-card>
          </v-col>
        </v-row>

        <!-- 最近商品 -->
        <v-card>
          <v-card-title class="d-flex justify-space-between align-center">
            <span>最近商品</span>
            <v-btn size="small" variant="text" to="/products">
              查看全部
              <v-icon end size="16">mdi-arrow-right</v-icon>
            </v-btn>
          </v-card-title>
          <v-divider />
          <v-data-table
            :headers="productHeaders"
            :items="recentProducts"
            :items-per-page="10"
            hide-default-footer
            class="border-0 rounded-0"
          >
            <template #item.name="{ item }">
              <div class="d-flex align-center py-2">
                <v-avatar size="40" rounded class="mr-3">
                  <v-img v-if="item.images?.length" :src="item.images[0]" cover />
                  <v-icon v-else color="grey">mdi-image-off</v-icon>
                </v-avatar>
                <span class="text-truncate" style="max-width: 200px;">{{ item.name }}</span>
              </div>
            </template>
            <template #item.status="{ item }">
              <v-chip :color="getStatusColor(item.status)" size="small" variant="tonal">
                {{ item.status_text }}
              </v-chip>
            </template>
            <template #item.price="{ item }">
              <template v-if="item.price_range.min === item.price_range.max">
                ¥{{ Number(item.price_range.min).toFixed(2) }}
              </template>
              <template v-else>
                ¥{{ Number(item.price_range.min).toFixed(2) }} - ¥{{ Number(item.price_range.max).toFixed(2) }}
              </template>
            </template>
          </v-data-table>
        </v-card>
      </v-col>

      <!-- 右侧：商户信息 + 待处理工单 + 快捷操作 -->
      <v-col cols="12" lg="4">
        <v-card>
          <v-card-title>当前商户</v-card-title>
          <v-divider />
          <v-card-text>
            <div class="d-flex align-center">
              <v-avatar size="56" color="grey-lighten-3" class="mr-4">
                <v-img v-if="authStore.currentMerchant?.logo" :src="authStore.currentMerchant.logo" />
                <v-icon v-else size="28">mdi-store</v-icon>
              </v-avatar>
              <div>
                <div class="text-h6 font-weight-medium">{{ authStore.currentMerchant?.name }}</div>
                <div class="text-body-2 text-grey">商户编号：{{ authStore.currentMerchant?.code }}</div>
              </div>
            </div>
            
            <!-- 嵌入配置信息 -->
            <v-divider class="my-3" />
            <div class="embed-config">
              <div class="text-subtitle-2 font-weight-medium mb-2">嵌入配置</div>
              <div class="config-row">
                <span class="config-label">Secret Key:</span>
                <div class="config-value">
                  <code v-if="embedConfig.secret_key" class="value-text" :title="embedConfig.secret_key">
                    {{ embedConfig.secret_key }}
                  </code>
                  <span v-else class="text-grey-lighten-1">未配置</span>
                </div>
                <v-btn
                  v-if="embedConfig.secret_key"
                  icon="mdi-content-copy"
                  size="x-small"
                  variant="text"
                  @click="copyToClipboard(embedConfig.secret_key!)"
                />
              </div>
              <div class="config-row">
                <span class="config-label">H5 地址:</span>
                <div class="config-value">
                  <span v-if="embedConfig.h5_base_url" class="value-text" :title="embedConfig.h5_base_url">
                    {{ embedConfig.h5_base_url }}
                  </span>
                  <span v-else class="text-grey-lighten-1">未配置</span>
                </div>
                <v-btn
                  v-if="embedConfig.h5_base_url"
                  icon="mdi-content-copy"
                  size="x-small"
                  variant="text"
                  @click="copyToClipboard(embedConfig.h5_base_url!)"
                />
              </div>
            </div>
          </v-card-text>
        </v-card>

        <!-- 待处理工单 -->
        <v-card class="mt-4">
          <v-card-title class="d-flex justify-space-between align-center">
            <div class="d-flex align-center">
              <span>待处理工单</span>
              <v-chip v-if="pendingTickets.length > 0" color="error" size="x-small" class="ml-2">
                {{ pendingTickets.length }}
              </v-chip>
            </div>
            <v-btn size="small" variant="text" to="/after-sale-tickets">
              全部
              <v-icon end size="16">mdi-arrow-right</v-icon>
            </v-btn>
          </v-card-title>
          <v-divider />
          <v-card-text v-if="pendingTickets.length === 0" class="text-center text-grey py-6">
            <v-icon size="48" color="grey-lighten-1">mdi-check-circle-outline</v-icon>
            <div class="mt-2">暂无待处理工单</div>
          </v-card-text>
          <v-list v-else density="compact" class="py-0">
            <v-list-item
              v-for="ticket in pendingTickets"
              :key="ticket.id"
              :to="`/after-sale-tickets/${ticket.ticket_no}`"
              class="py-2"
            >
              <template #prepend>
                <v-avatar :color="getTicketTypeColor(ticket.request_type)" size="32">
                  <v-icon size="16" color="white">{{ getTicketTypeIcon(ticket.request_type) }}</v-icon>
                </v-avatar>
              </template>
              <v-list-item-title class="text-body-2">
                {{ ticket.request_type_text }} · {{ ticket.user.name }}
              </v-list-item-title>
              <v-list-item-subtitle class="text-caption">
                {{ ticket.order.order_no }} · ¥{{ ticket.order.total_amount.toFixed(2) }}
              </v-list-item-subtitle>
              <template #append>
                <v-chip :color="getTicketStatusColor(ticket.status)" size="x-small" variant="tonal">
                  {{ ticket.status_text }}
                </v-chip>
              </template>
            </v-list-item>
          </v-list>
        </v-card>

        <!-- 快捷操作 -->
        <v-card class="mt-4">
          <v-card-title>快捷操作</v-card-title>
          <v-divider />
          <v-card-text>
            <v-btn block color="primary" class="mb-2" to="/products/new">
              <v-icon start>mdi-plus</v-icon>
              添加商品
            </v-btn>
            <v-btn block variant="outlined" class="mb-2" to="/orders">
              <v-icon start>mdi-clipboard-list</v-icon>
              订单管理
            </v-btn>
            <v-btn block variant="outlined" to="/marketplace">
              <v-icon start>mdi-shopping</v-icon>
              商品市场
            </v-btn>
          </v-card-text>
        </v-card>
      </v-col>
    </v-row>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { getDashboard, type DashboardStats, type DashboardProduct, type DashboardTicket, type EmbedConfig } from '@/api/dashboard'

const authStore = useAuthStore()

const stats = ref<DashboardStats>({
  total_products: 0,
  active_products: 0,
  pending_shipment_orders: 0,
  total_customers: 0,
  total_orders: 0,
  total_tickets: 0,
})

const embedConfig = ref<EmbedConfig>({
  secret_key: null,
  h5_base_url: null,
})

const recentProducts = ref<DashboardProduct[]>([])
const pendingTickets = ref<DashboardTicket[]>([])

const productHeaders = [
  { title: '商品名称', key: 'name', sortable: false },
  { title: '价格', key: 'price', sortable: false, align: 'end' as const },
  { title: '库存', key: 'stock', sortable: false, align: 'end' as const },
  { title: '状态', key: 'status', sortable: false },
]

const getStatusColor = (status: string) => {
  const map: Record<string, string> = {
    draft: 'grey',
    active: 'success',
    inactive: 'warning',
    pending_review: 'info',
    banned: 'error',
  }
  return map[status] || 'grey'
}

const getTicketTypeIcon = (type: string) => {
  const map: Record<string, string> = {
    refund: 'mdi-cash-refund',
    return_refund: 'mdi-package-variant-closed-remove',
    exchange: 'mdi-swap-horizontal',
    reshipment: 'mdi-truck-delivery',
  }
  return map[type] || 'mdi-ticket'
}

const getTicketTypeColor = (type: string) => {
  const map: Record<string, string> = {
    refund: 'warning',
    return_refund: 'error',
    exchange: 'info',
    reshipment: 'primary',
  }
  return map[type] || 'grey'
}

const getTicketStatusColor = (status: string) => {
  const map: Record<string, string> = {
    pending: 'warning',
    processing: 'info',
    completed: 'success',
    closed: 'grey',
    cancelled: 'grey',
  }
  return map[status] || 'grey'
}

const loadDashboardData = async () => {
  try {
    const { data } = await getDashboard()
    stats.value = data.data.stats
    embedConfig.value = data.data.embed_config
    recentProducts.value = data.data.recent_products
    pendingTickets.value = data.data.pending_tickets
  } catch {
    // 错误已由 axios 拦截器统一处理
  }
}

// 复制到剪贴板
const copyToClipboard = async (text: string) => {
  try {
    await navigator.clipboard.writeText(text)
    // 可选：显示复制成功提示
  } catch {
    // 降级方案
    const textarea = document.createElement('textarea')
    textarea.value = text
    document.body.appendChild(textarea)
    textarea.select()
    document.execCommand('copy')
    document.body.removeChild(textarea)
  }
}

onMounted(() => {
  loadDashboardData()
})
</script>

<style scoped>
.cursor-pointer {
  cursor: pointer;
  transition: transform 0.2s, box-shadow 0.2s;
}

.cursor-pointer:hover {
  transform: translateY(-2px);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1) !important;
}

.config-row {
  display: flex;
  align-items: center;
  margin-bottom: 8px;
}

.config-row:last-child {
  margin-bottom: 0;
}

.config-label {
  flex-shrink: 0;
  width: 80px;
  font-size: 14px;
  color: #757575;
  white-space: nowrap;
}

.config-value {
  flex: 1;
  min-width: 0;
  overflow: hidden;
}

.value-text {
  display: block;
  font-size: 14px;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
</style>
