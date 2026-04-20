<template>
  <div class="order-list-page">
    <!-- 订单状态选项卡 -->
    <van-tabs v-model:active="activeTab" @change="handleTabChange">
      <van-tab title="全部" name="all" />
      <van-tab title="待付款" name="pending_payment" />
      <van-tab title="待发货" name="paid" />
      <van-tab title="待收货" name="shipped" />
      <van-tab title="已完成" name="completed" />
    </van-tabs>

    <!-- 订单列表（可滚动区域） -->
    <div class="order-scroll-area">
      <van-list
        v-model:loading="loading"
        :finished="finished"
        :finished-text="orders.length > 0 ? '没有更多了' : ''"
        @load="loadOrders"
      >
      <div class="order-list">
        <div v-for="order in orders" :key="order.order_no" class="order-card" @click="goDetail(order)">
          <div class="order-header">
            <span class="order-no">订单号：{{ order.order_no }}</span>
            <span class="order-status" :class="order.status">{{ order.status_text }}</span>
          </div>
          <!-- 售后状态提示 -->
          <div v-if="order.after_sale_tickets?.length" class="after-sale-notice" :class="getAfterSaleNoticeClass(order.after_sale_tickets)">
            <van-icon name="info-o" />
            <span>{{ getAfterSaleTagText(order.after_sale_tickets) }}</span>
          </div>
          
          <div class="order-products">
            <div v-for="item in order.items.slice(0, 3)" :key="item.id" class="order-item">
              <van-image :src="item.product_image" fit="cover" class="item-image">
                <template #error>
                  <div class="image-placeholder">
                    <van-icon name="photo-o" />
                  </div>
                </template>
              </van-image>
              <div class="item-info">
                <div class="item-name text-ellipsis">{{ item.product_name }}</div>
                <div class="item-sku" v-if="item.sku_specs && formatSpecs(item.sku_specs).length">
                  <span v-for="(spec, idx) in formatSpecs(item.sku_specs)" :key="idx" class="spec-tag">{{ spec }}</span>
                </div>
                <div class="item-bottom">
                  <span class="item-price">¥{{ item.unit_price }}</span>
                  <span class="item-quantity">x{{ item.quantity }}</span>
                </div>
              </div>
            </div>
            <!-- 超过3个商品时显示省略提示 -->
            <div v-if="order.items.length > 3" class="order-items-more">
              <span>还有 {{ order.items.length - 3 }} 件商品</span>
              <van-icon name="arrow" />
            </div>
          </div>

          <div class="order-footer">
            <span class="order-total">
              共{{ order.items.reduce((sum, item) => sum + item.quantity, 0) }}件商品，合计：
              <span class="total-price">¥{{ order.total_amount }}</span>
            </span>
            <div class="order-actions" v-if="canApplyAfterSale(order)" @click.stop>
              <van-button 
                size="small" 
                plain 
                type="default"
                @click="handleApplyAfterSale(order)"
              >
                申请售后
              </van-button>
            </div>
          </div>
        </div>
      </div>
    </van-list>

    <!-- 空状态 -->
    <van-empty v-if="!loading && orders.length === 0" description="暂无订单" />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, watch } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import orderApi from '@/api/order'
import type { Order, OrderStatus } from '@/types'
import { isValidOrderStatus } from '@/constants/order'

const router = useRouter()
const route = useRoute()

const activeTab = ref('all')
const orders = ref<Order[]>([])
const loading = ref(false)
const finished = ref(false)
const page = ref(1)
const loadVersion = ref(0)

// 格式化规格信息
const formatSpecs = (specs: any): string[] => {
  if (!specs) return []
  if (typeof specs === 'string') return [specs]
  if (typeof specs === 'object') {
    return Object.entries(specs).map(([k, v]) => `${k}: ${v}`)
  }
  return []
}

// 获取售后提示框的样式类
const getAfterSaleNoticeClass = (tickets: any[]) => {
  if (!tickets?.length) return ''
  // 终态状态（与后端 active scope 保持一致）
  const terminalStatuses = ['closed', 'cancelled', 'rejected']
  // 优先显示待处理状态
  const hasPending = tickets.some(t => t.status === 'pending')
  if (hasPending) return 'notice-pending'
  // 处理中状态（包含已退货、已换货、已退款等未完结状态）
  const hasProcessing = tickets.some(t => !terminalStatuses.includes(t.status) && t.status !== 'pending')
  if (hasProcessing) return 'notice-processing'
  // 全部已完结
  return 'notice-completed'
}

// 获取售后标签文本
const getAfterSaleTagText = (tickets: any[]) => {
  if (!tickets?.length) return ''
  const terminalStatuses = ['closed', 'cancelled', 'rejected']
  // 优先显示待处理状态
  const pendingTicket = tickets.find(t => t.status === 'pending')
  if (pendingTicket) return '售后待处理'
  // 处理中状态
  const processingTicket = tickets.find(t => !terminalStatuses.includes(t.status) && t.status !== 'pending')
  if (processingTicket) return '售后处理中'
  // 全部已完结
  return '售后已完结'
}

// 判断是否有未完结的售后工单
const hasUnfinishedAfterSale = (order: any) => {
  if (!order.after_sale_tickets?.length) return false
  const terminalStatuses = ['closed', 'cancelled', 'rejected']
  return order.after_sale_tickets.some((t: any) => !terminalStatuses.includes(t.status))
}

// 判断是否可以申请售后
const canApplyAfterSale = (order: any) => {
  // 只有已支付、已发货、已收货、已完成的订单可以申请售后
  const allowedStatuses = ['paid', 'shipped', 'received', 'completed']
  if (!allowedStatuses.includes(order.status)) return false
  
  // 如果有未完结的售后工单，不允许再次申请
  if (hasUnfinishedAfterSale(order)) return false
  
  // 如果已完成超过 15 天，不允许申请售后
  if (order.status === 'completed' && order.completed_at) {
    const completedDate = new Date(order.completed_at)
    const now = new Date()
    const diffDays = (now.getTime() - completedDate.getTime()) / (1000 * 60 * 60 * 24)
    if (diffDays > 15) return false
  }
  
  return true
}

// 申请售后
const handleApplyAfterSale = (order: any) => {
  router.push({ name: 'after-sale-apply', query: { orderNo: order.order_no } })
}

// Tab 切换 - 更新路由（push 记录历史，可返回上一个 tab）
const handleTabChange = (name: string) => {
  // 更新路由参数
  router.push({
    name: 'orders',
    query: name === 'all' ? {} : { status: name }
  })
}

// 重置并加载列表
const resetAndLoad = () => {
  loadVersion.value++
  orders.value = []
  page.value = 1
  finished.value = false
  loading.value = true
  loadOrders()
}

// 加载订单
const loadOrders = async () => {
  if (finished.value) return
  
  const version = loadVersion.value
  try {
    const status = activeTab.value === 'all' ? undefined : activeTab.value
    const response = await orderApi.list(page.value, status)
    
    // 版本不一致说明已切换 tab，丢弃旧请求结果
    if (version !== loadVersion.value) return
    
    if (response.data.success) {
      const newOrders = response.data.data.orders || []
      orders.value.push(...newOrders)
      
      if (newOrders.length < 10) {
        finished.value = true
      } else {
        page.value++
      }
    }
  } catch (error) {
    if (version !== loadVersion.value) return
    console.error('加载订单失败:', error)
    finished.value = true
  } finally {
    if (version === loadVersion.value) {
      loading.value = false
    }
  }
}

// 跳转订单详情
const goDetail = (order: Order) => {
  router.push({ name: 'order-detail', params: { orderNo: order.order_no } })
}

onMounted(() => {
  // 从路由参数中获取状态，没有则默认全部
  const status = route.query.status as string
  if (status && isValidOrderStatus(status)) {
    activeTab.value = status
  } else {
    activeTab.value = 'all'
  }
})

// 监听路由变化，同步 tab 并刷新列表
watch(() => route.query.status, (newStatus) => {
  const status = (newStatus as string) || 'all'
  const validStatus = isValidOrderStatus(status) ? status : 'all'
  
  if (activeTab.value !== validStatus) {
    activeTab.value = validStatus
  }
  resetAndLoad()
}, { immediate: false })
</script>

<style scoped lang="scss">
.order-list-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);

  :deep(.van-tabs) {
    flex-shrink: 0;
  }
}

.order-scroll-area {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
}

.order-list {
  padding: 12px;
}

.order-card {
  background-color: #fff;
  border-radius: 8px;
  padding: 12px;
  margin-bottom: 12px;
}

.order-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 8px;
  
  .order-no {
    font-size: 12px;
    color: var(--text-color-secondary);
  }
  
  .order-status {
    font-size: 13px;
    font-weight: 500;
    
    &.pending_payment {
      color: var(--danger-color);
    }
    
    &.paid,
    &.shipped {
      color: var(--primary-color);
    }
    
    &.completed,
    &.received {
      color: var(--success-color);
    }
    
    &.cancelled {
      color: var(--text-color-secondary);
    }
  }
}

.after-sale-notice {
  display: flex;
  align-items: center;
  gap: 4px;
  padding: 6px 10px;
  margin-bottom: 8px;
  border-radius: 4px;
  font-size: 12px;
  border: 1px solid transparent;
  
  .van-icon {
    font-size: 14px;
  }
  
  // 待处理：橙色
  &.notice-pending {
    background-color: #fff7e6;
    color: #fa8c16;
    border-color: #ffd591;
  }
  
  // 处理中：蓝色
  &.notice-processing {
    background-color: #e6f7ff;
    color: #1890ff;
    border-color: #91d5ff;
  }
  
  // 已完结：绿色
  &.notice-completed {
    background-color: #f6ffed;
    color: #52c41a;
    border-color: #b7eb8f;
  }
}

.order-products {
  border-top: 1px solid var(--border-color);
  border-bottom: 1px solid var(--border-color);
  padding: 12px 0;
}

.order-items-more {
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 8px 0;
  color: var(--text-color-secondary);
  font-size: 12px;
  
  .van-icon {
    margin-left: 4px;
    font-size: 12px;
  }
}

.order-item {
  display: flex;
  margin-bottom: 12px;
  
  &:last-child {
    margin-bottom: 0;
  }
  
  .item-image {
    width: 80px;
    height: 80px;
    border-radius: 4px;
    flex-shrink: 0;
    margin-right: 12px;
  }
  
  .item-info {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    
    .item-name {
      font-size: 14px;
      font-weight: 500;
      margin-bottom: 4px;
      color: var(--text-color);
    }
    
    .item-sku {
      display: flex;
      flex-wrap: wrap;
      gap: 4px;
      margin-bottom: 4px;

      .spec-tag {
        display: inline-block;
        font-size: 11px;
        color: #666;
        background: #f5f5f5;
        border-radius: 3px;
        padding: 1px 6px;
        line-height: 18px;
      }
    }

    .item-bottom {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-top: auto;
      
      .item-price {
        font-size: 14px;
        color: var(--danger-color);
        font-weight: 500;
      }
      
      .item-quantity {
        font-size: 12px;
        color: var(--text-color-secondary);
      }
    }
  }
}

.order-footer {
  padding-top: 12px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  
  .order-total {
    font-size: 13px;
    color: var(--text-color);
    
    .total-price {
      color: var(--danger-color);
      font-weight: 500;
    }
  }
  
  .order-actions {
    display: flex;
    gap: 8px;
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
</style>
