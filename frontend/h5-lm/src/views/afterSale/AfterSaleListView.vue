<template>
  <div class="after-sale-page">
    <!-- 状态选项卡 -->
    <van-tabs v-model:active="activeTab" @change="handleTabChange">
      <van-tab title="全部" name="all" />
      <van-tab title="处理中" name="processing" />
      <van-tab title="已完成" name="completed" />
    </van-tabs>

    <!-- 工单列表（可滚动区域） -->
    <div class="ticket-scroll-area">
      <van-list
        v-model:loading="loading"
        :finished="finished"
        :finished-text="tickets.length > 0 ? '没有更多了' : ''"
        @load="loadTickets"
    >
      <div class="ticket-list">
        <div 
          v-for="ticket in tickets" 
          :key="ticket.ticket_no" 
          class="ticket-card"
          @click="goDetail(ticket)"
        >
          <!-- 工单头部 -->
          <div class="ticket-header">
            <span class="ticket-type">{{ ticket.request_type_text }}</span>
            <span class="ticket-status" :class="ticket.status">{{ ticket.status_text }}</span>
          </div>

          <!-- 订单商品信息 -->
          <div class="ticket-content">
            <div class="order-no">订单号：{{ ticket.order.order_no }}</div>
            <div class="product-thumbs">
              <van-image
                v-for="item in ticket.order.items?.slice(0, 4)"
                :key="item.id"
                :src="item.sku_image || item.product_image"
                fit="cover"
                class="thumb-image"
              >
                <template #error>
                  <div class="image-placeholder">
                    <van-icon name="photo-o" />
                  </div>
                </template>
              </van-image>
              <div v-if="ticket.order.item_count > 4" class="thumb-more">
                +{{ ticket.order.item_count - 4 }}
              </div>
            </div>
          </div>

          <!-- 工单信息 -->
          <div class="ticket-info">
            <div class="info-row">
              <span class="label">申请原因：</span>
              <span class="value text-ellipsis">{{ ticket.reason }}</span>
            </div>
            <div class="info-row" v-if="ticket.refund_amount">
              <span class="label">退款金额：</span>
              <span class="value refund-amount">¥{{ ticket.refund_amount }}</span>
            </div>
          </div>

          <!-- 工单底部 -->
          <div class="ticket-footer">
            <span class="ticket-time">{{ ticket.created_at }}</span>
            <van-icon name="arrow" class="arrow-icon" />
          </div>
        </div>
      </div>
    </van-list>

    <!-- 空状态 -->
    <van-empty v-if="!loading && tickets.length === 0" description="暂无售后工单" />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, watch } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import afterSaleApi from '@/api/afterSale'

const router = useRouter()
const route = useRoute()

const activeTab = ref('all')
const tickets = ref<any[]>([])
const loading = ref(false)
const finished = ref(false)
const page = ref(1)

// Tab 切换
const handleTabChange = () => {
  tickets.value = []
  page.value = 1
  finished.value = false
  loading.value = false
}

// 加载工单
const loadTickets = async () => {
  if (finished.value) return

  try {
    let status: string | undefined
    
    if (activeTab.value === 'completed') {
      // 已完成包含多个状态，后端需要支持或前端做多次请求
      // 这里简化处理，只查 closed 状态
      status = 'closed'
    } else if (activeTab.value !== 'all') {
      status = activeTab.value
    }

    const response = await afterSaleApi.list(page.value, status)

    if (response.data.success) {
      const newTickets = response.data.data.tickets || []
      tickets.value.push(...newTickets)

      if (newTickets.length < 10) {
        finished.value = true
      } else {
        page.value++
      }
    }
  } catch (error) {
    console.error('加载售后工单失败:', error)
    finished.value = true
  } finally {
    loading.value = false
  }
}

// 跳转详情
const goDetail = (ticket: any) => {
  router.push({ name: 'after-sale-detail', params: { ticketNo: ticket.ticket_no } })
}

// 有效的 tab 值
const validTabs = ['all', 'processing', 'completed']

onMounted(() => {
  const status = route.query.status as string
  if (status && validTabs.includes(status)) {
    activeTab.value = status
  }
})

watch(() => route.query.status, (status) => {
  if (status && typeof status === 'string' && validTabs.includes(status)) {
    activeTab.value = status
    handleTabChange()
  }
})
</script>

<style scoped lang="scss">
.after-sale-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);

  :deep(.van-tabs) {
    flex-shrink: 0;
  }
}

.ticket-scroll-area {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
}

.ticket-list {
  padding: 12px;
}

.ticket-card {
  background-color: #fff;
  border-radius: 8px;
  padding: 12px;
  margin-bottom: 12px;
}

.ticket-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;

  .ticket-type {
    font-size: 14px;
    font-weight: 500;
    color: var(--text-color);
  }

  .ticket-status {
    font-size: 13px;
    font-weight: 500;

    &.pending,
    &.processing {
      color: var(--warning-color);
    }

    &.pending_return,
    &.returned {
      color: var(--primary-color);
    }

    &.exchanged,
    &.refunded,
    &.closed {
      color: var(--success-color);
    }

    &.cancelled,
    &.rejected {
      color: var(--text-color-secondary);
    }
  }
}

.ticket-content {
  padding: 12px 0;
  border-top: 1px solid var(--border-color);
  border-bottom: 1px solid var(--border-color);

  .order-no {
    font-size: 12px;
    color: var(--text-color-secondary);
    margin-bottom: 8px;
  }
}

.product-thumbs {
  display: flex;
  align-items: center;
  gap: 8px;

  .thumb-image {
    width: 48px;
    height: 48px;
    border-radius: 4px;
    flex-shrink: 0;
  }

  .thumb-more {
    width: 48px;
    height: 48px;
    border-radius: 4px;
    background: #f5f5f5;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 13px;
    color: #999;
    flex-shrink: 0;
  }
}

.ticket-info {
  padding: 12px 0;

  .info-row {
    display: flex;
    align-items: center;
    margin-bottom: 4px;

    &:last-child {
      margin-bottom: 0;
    }

    .label {
      font-size: 12px;
      color: var(--text-color-secondary);
      flex-shrink: 0;
    }

    .value {
      font-size: 12px;
      color: var(--text-color);
      flex: 1;
      min-width: 0;
    }

    .refund-amount {
      color: var(--danger-color);
      font-weight: 500;
    }
  }
}

.ticket-footer {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding-top: 12px;
  border-top: 1px solid var(--border-color);

  .ticket-time {
    font-size: 12px;
    color: var(--text-color-secondary);
  }

  .arrow-icon {
    color: var(--text-color-secondary);
    font-size: 14px;
  }
}

.image-placeholder {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  background-color: #f5f5f5;

  .van-icon {
    font-size: 20px;
    color: #c8c9cc;
  }
}

.text-ellipsis {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.empty-icon {
  display: flex;
  justify-content: center;
  align-items: center;
  width: 100%;
}
</style>
