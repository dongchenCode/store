<template>
  <div class="page-container">
    <div class="page-header">
      <h1>控制台</h1>
      <p>欢迎使用管理后台</p>
    </div>

    <!-- 统计卡片 -->
    <v-row class="mb-4">
      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/merchants')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">商户数量</div>
              <div class="text-h4 font-weight-bold">{{ stats.total_merchants }}</div>
            </div>
            <v-avatar color="primary" size="48">
              <v-icon color="white">mdi-store</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/merchant-users')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">商户用户</div>
              <div class="text-h4 font-weight-bold">{{ stats.total_merchant_users }}</div>
            </div>
            <v-avatar color="indigo" size="48">
              <v-icon color="white">mdi-account-group</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/products')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">在售商品</div>
              <div class="text-h4 font-weight-bold">{{ stats.active_products }}</div>
            </div>
            <v-avatar color="success" size="48">
              <v-icon color="white">mdi-package-variant</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/products?status=pending_review')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">待审核</div>
              <div class="text-h4 font-weight-bold">{{ stats.pending_products }}</div>
            </div>
            <v-avatar color="warning" size="48">
              <v-icon color="white">mdi-clock-outline</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/categories')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">商品分类</div>
              <div class="text-h4 font-weight-bold">{{ stats.total_categories }}</div>
            </div>
            <v-avatar color="teal" size="48">
              <v-icon color="white">mdi-tag-multiple</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/orders')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">订单数</div>
              <div class="text-h4 font-weight-bold">{{ stats.total_orders }}</div>
            </div>
            <v-avatar color="blue" size="48">
              <v-icon color="white">mdi-clipboard-list</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/after-sale-tickets')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">工单数</div>
              <div class="text-h4 font-weight-bold">{{ stats.total_tickets }}</div>
            </div>
            <v-avatar color="orange" size="48">
              <v-icon color="white">mdi-ticket-confirmation</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" sm="6" md="4" lg="3">
        <v-card class="pa-4 cursor-pointer" @click="$router.push('/customers')">
          <div class="d-flex align-center justify-space-between">
            <div>
              <div class="text-body-2 text-grey mb-1">客户数</div>
              <div class="text-h4 font-weight-bold">{{ stats.total_customers }}</div>
            </div>
            <v-avatar color="purple" size="48">
              <v-icon color="white">mdi-account-multiple</v-icon>
            </v-avatar>
          </div>
        </v-card>
      </v-col>
    </v-row>

    <!-- 待审核商品 & 最近售后工单 -->
    <v-row>
      <v-col cols="12" md="6">
        <v-card class="dashboard-card">
          <div class="card-header">
            <div class="card-title">
              <v-icon size="18" color="warning">mdi-clock-outline</v-icon>
              <span>待审核商品</span>
              <v-chip v-if="stats.pending_products > 0" color="warning" size="x-small" variant="flat">
                {{ stats.pending_products }}
              </v-chip>
            </div>
            <v-btn variant="text" size="small" color="primary" to="/products?status=pending_review">
              查看全部
              <v-icon size="16" class="ml-1">mdi-arrow-right</v-icon>
            </v-btn>
          </div>
          <v-divider />
          <div class="card-body">
            <div v-if="pendingProducts.length === 0" class="empty-state">
              <v-icon size="48" color="grey-lighten-1">mdi-check-circle-outline</v-icon>
              <p>暂无待审核商品</p>
            </div>
            <div v-else class="item-list">
              <router-link
                v-for="product in pendingProducts"
                :key="product.id"
                :to="{ name: 'product-detail', params: { id: product.id } }"
                class="list-item"
              >
                <div class="item-image">
                  <v-img v-if="product.main_image" :src="product.main_image" cover />
                  <v-icon v-else color="grey-lighten-1" size="20">mdi-image-off</v-icon>
                </div>
                <div class="item-content">
                  <div class="item-name">{{ product.name }}</div>
                  <div class="item-meta">
                    <span>{{ product.merchant_name }}</span>
                    <span class="dot">·</span>
                    <span>{{ product.created_at }}</span>
                  </div>
                </div>
                <div v-if="product.price" class="item-price">
                  ¥{{ product.price.toFixed(2) }}
                </div>
              </router-link>
            </div>
          </div>
        </v-card>
      </v-col>

      <v-col cols="12" md="6">
        <v-card class="dashboard-card">
          <div class="card-header">
            <div class="card-title">
              <v-icon size="18" color="orange">mdi-headset</v-icon>
              <span>最近售后工单</span>
            </div>
            <v-btn variant="text" size="small" color="primary" to="/after-sale-tickets">
              查看全部
              <v-icon size="16" class="ml-1">mdi-arrow-right</v-icon>
            </v-btn>
          </div>
          <v-divider />
          <div class="card-body">
            <div v-if="recentTickets.length === 0" class="empty-state">
              <v-icon size="48" color="grey-lighten-1">mdi-ticket-outline</v-icon>
              <p>暂无售后工单</p>
            </div>
            <div v-else class="item-list">
              <router-link
                v-for="ticket in recentTickets"
                :key="ticket.id"
                :to="{ name: 'after-sale-ticket-detail', params: { id: ticket.ticket_no } }"
                class="list-item"
              >
                <div class="item-icon" :class="`bg-${getTicketStatusColor(ticket.status)}`">
                  <v-icon size="16" color="white">{{ getTicketTypeIcon(ticket.request_type) }}</v-icon>
                </div>
                <div class="item-content">
                  <div class="item-name">
                    {{ ticket.request_type_text }}
                    <v-chip 
                      :color="getTicketStatusColor(ticket.status)" 
                      size="x-small" 
                      variant="tonal"
                      class="ml-2"
                    >
                      {{ ticket.status_text }}
                    </v-chip>
                  </div>
                  <div class="item-meta">
                    <span>{{ ticket.order_no }}</span>
                    <span class="dot">·</span>
                    <span>{{ ticket.created_at }}</span>
                  </div>
                </div>
                <div v-if="ticket.request_amount" class="item-price text-error">
                  ¥{{ Number(ticket.request_amount).toFixed(2) }}
                </div>
              </router-link>
            </div>
          </div>
        </v-card>
      </v-col>
    </v-row>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { getDashboard, type DashboardStats } from '@/api/dashboard'

const stats = ref<DashboardStats>({
  total_merchants: 0,
  total_merchant_users: 0,
  active_products: 0,
  pending_products: 0,
  banned_products: 0,
  total_categories: 0,
  total_orders: 0,
  total_tickets: 0,
  total_customers: 0,
})

const recentTickets = ref<any[]>([])
const pendingProducts = ref<any[]>([])

// 售后工单类型图标
const getTicketTypeIcon = (type: string) => {
  const icons: Record<string, string> = {
    return_refund: 'mdi-package-variant-closed-remove',
    exchange: 'mdi-swap-horizontal',
    refund_only: 'mdi-cash-refund',
    reshipment: 'mdi-truck-delivery',
    other: 'mdi-help-circle'
  }
  return icons[type] || 'mdi-help-circle'
}

// 售后工单状态颜色
const getTicketStatusColor = (status: string) => {
  const colors: Record<string, string> = {
    pending: 'warning',
    processing: 'info',
    pending_return: 'purple',
    returned: 'indigo',
    exchanged: 'success',
    refunded: 'success',
    closed: 'grey',
    cancelled: 'grey',
    rejected: 'error'
  }
  return colors[status] || 'grey'
}

const loadDashboardData = async () => {
  try {
    const { data } = await getDashboard()
    stats.value = data.data.stats
    recentTickets.value = data.data.recent_tickets || []
    pendingProducts.value = data.data.pending_products || []
  } catch {
    // 错误已由 axios 拦截器统一处理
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

/* Dashboard Card Styles */
.dashboard-card {
  height: 100%;
}

.card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 16px 20px;
}

.card-title {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 15px;
  font-weight: 600;
  color: #1a1a1a;
}

.card-body {
  padding: 0;
}

.empty-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 48px 20px;
  color: #9e9e9e;
}

.empty-state p {
  margin-top: 12px;
  font-size: 14px;
}

.item-list {
  display: flex;
  flex-direction: column;
}

.list-item {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 12px 20px;
  text-decoration: none;
  color: inherit;
  transition: background-color 0.15s;
  border-bottom: 1px solid rgba(0, 0, 0, 0.04);
}

.list-item:last-child {
  border-bottom: none;
}

.list-item:hover {
  background-color: rgba(0, 0, 0, 0.02);
}

.item-image {
  width: 44px;
  height: 44px;
  border-radius: 8px;
  overflow: hidden;
  background-color: #f5f5f5;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}

.item-icon {
  width: 36px;
  height: 36px;
  border-radius: 8px;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}

.item-icon.bg-warning { background-color: #fb8c00; }
.item-icon.bg-info { background-color: #2196f3; }
.item-icon.bg-purple { background-color: #9c27b0; }
.item-icon.bg-indigo { background-color: #3f51b5; }
.item-icon.bg-success { background-color: #4caf50; }
.item-icon.bg-grey { background-color: #9e9e9e; }
.item-icon.bg-error { background-color: #f44336; }

.item-content {
  flex: 1;
  min-width: 0;
}

.item-name {
  font-size: 14px;
  font-weight: 500;
  color: #1a1a1a;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  display: flex;
  align-items: center;
}

.item-meta {
  display: flex;
  align-items: center;
  gap: 4px;
  font-size: 12px;
  color: #757575;
  margin-top: 2px;
}

.item-meta .dot {
  color: #bdbdbd;
}

.item-price {
  font-size: 14px;
  font-weight: 600;
  color: #1976d2;
  flex-shrink: 0;
}
</style>
