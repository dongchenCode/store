<template>
  <div class="order-detail-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 加载状态 -->
      <div v-if="loading" class="loading-section">
        <van-loading type="spinner" />
      </div>

    <template v-else-if="order">
      <!-- 订单状态 -->
      <div class="status-section" :class="order.status">
        <van-icon :name="getStatusIcon(order.status)" class="status-icon" />
        <div class="status-text">{{ order.status_text }}</div>
      </div>

      <!-- 收货地址 -->
      <div class="address-section">
        <van-icon name="location-o" class="address-icon" />
        <div class="address-info">
          <div class="address-name">
            {{ order.shipping_address?.name }}
            <span class="address-phone">{{ order.shipping_address?.phone }}</span>
          </div>
          <div class="address-detail">{{ order.shipping_address?.full_address }}</div>
        </div>
      </div>

      <!-- 物流信息 -->
      <div v-if="order.shipments && order.shipments.length > 0" class="logistics-section">
        <div class="section-header">
          <van-icon name="logistics" class="section-icon" />
          <span class="section-title">物流信息</span>
          <van-tag v-if="order.shipments_status" type="primary" size="medium">{{ order.shipments_status }}</van-tag>
        </div>
        
        <!-- 多包裹 -->
        <div v-for="(shipment, index) in order.shipments" :key="shipment.id" class="shipment-card">
          <div class="shipment-header" @click="toggleShipment(shipment.id)">
            <div class="shipment-info">
              <div class="shipment-title">
                包裹 {{ index + 1 }}
                <span v-if="shipment.remark" class="shipment-remark">（{{ shipment.remark }}）</span>
              </div>
              <div class="shipment-company">{{ shipment.shipping_company_name }}</div>
              <div class="shipment-no">{{ shipment.shipping_no }}</div>
            </div>
            <div class="shipment-status">
              <van-tag :type="getShipmentStatusType(shipment.status)" size="medium">{{ shipment.status_text }}</van-tag>
              <van-icon :name="expandedShipments.includes(shipment.id) ? 'arrow-up' : 'arrow-down'" class="expand-icon" />
            </div>
          </div>
          
          <!-- 物流跟踪时间轴 -->
          <div v-show="expandedShipments.includes(shipment.id)" class="tracking-timeline">
            <div v-if="!shipment.tracking_data?.data?.length" class="no-tracking">
              暂无物流信息
            </div>
            <van-steps v-else direction="vertical" :active="0" active-color="#07c160">
              <van-step v-for="(record, idx) in shipment.tracking_data.data" :key="idx">
                <div class="tracking-item">
                  <div class="tracking-time">{{ record.ftime || record.time }}</div>
                  <div class="tracking-content">{{ record.context }}</div>
                </div>
              </van-step>
            </van-steps>
          </div>
        </div>
      </div>

      <!-- 商品列表（按会场分组） -->
      <template v-for="(group, index) in groupedItems" :key="group.venue_no || 'no-venue'">
        <!-- 会场分组 -->
        <div v-if="group.venue_no" class="venue-section">
          <div class="venue-header">
            <div class="venue-info">
              <van-icon name="shop-o" class="venue-icon" />
              <span class="venue-name">{{ group.venue_name }}</span>
            </div>
            <div class="venue-discount" v-if="group.total_venue_discount > 0">
              <van-tag type="warning" size="medium">
                {{ group.discount_description || `优惠 -¥${group.total_venue_discount}` }}
              </van-tag>
            </div>
          </div>
          <div class="products-section">
            <div v-for="item in group.items" :key="item.id" class="product-item">
              <van-image :src="item.product_image" fit="cover" class="product-image">
                <template #error>
                  <div class="image-placeholder">
                    <van-icon name="photo-o" />
                  </div>
                </template>
              </van-image>
              <div class="product-info">
                <div class="product-name text-ellipsis">{{ item.product_name }}</div>
                <div class="product-sku" v-if="item.sku_specs && formatSpecs(item.sku_specs).length">
                  <span v-for="(spec, idx) in formatSpecs(item.sku_specs)" :key="idx" class="spec-tag">{{ spec }}</span>
                </div>
                <div class="product-bottom">
                  <span class="product-price">¥{{ getItemPrice(item) }}</span>
                  <span class="product-quantity">x{{ item.quantity }}</span>
                </div>
              </div>
            </div>
          </div>
          <!-- 会场小计 -->
          <div class="venue-subtotal">
            <span>小计：</span>
            <span class="subtotal-price">¥{{ group.subtotal.toFixed(2) }}</span>
            <span v-if="group.total_venue_discount > 0" class="subtotal-discount">
              (已优惠 ¥{{ group.total_venue_discount.toFixed(2) }})
            </span>
          </div>
        </div>

        <!-- 非会场商品 -->
        <div v-else class="products-section">
          <div v-for="item in group.items" :key="item.id" class="product-item">
            <van-image :src="item.product_image" fit="cover" class="product-image">
              <template #error>
                <div class="image-placeholder">
                  <van-icon name="photo-o" />
                </div>
              </template>
            </van-image>
            <div class="product-info">
              <div class="product-name text-ellipsis">{{ item.product_name }}</div>
              <div class="product-sku" v-if="item.sku_specs && formatSpecs(item.sku_specs).length">
                <span v-for="(spec, idx) in formatSpecs(item.sku_specs)" :key="idx" class="spec-tag">{{ spec }}</span>
              </div>
              <div class="product-bottom">
                <span class="product-price">¥{{ getItemPrice(item) }}</span>
                <span class="product-quantity">x{{ item.quantity }}</span>
              </div>
            </div>
          </div>
        </div>
      </template>

      <!-- 订单信息 -->
      <div class="info-section">
        <van-cell-group inset>
          <van-cell title="订单编号" :value="order.order_no" />
          <van-cell title="下单时间" :value="order.created_at" />
          <van-cell title="支付方式" :value="order.payment_method || '在线支付'" />
          <van-cell v-if="order.shipped_at" title="发货时间" :value="order.shipped_at" />
          <van-cell v-if="order.remark" title="订单备注" :value="order.remark" />
        </van-cell-group>
      </div>

      <!-- 金额信息 -->
      <div class="amount-section">
        <van-cell-group inset>
          <van-cell title="商品总额" :value="`¥${order.product_amount}`" />
          <van-cell title="运费" :value="`¥${order.shipping_fee || 0}`" />
          <van-cell v-if="order.venue_discount_amount > 0" title="会场折扣" :label="order.venue_discount_snapshot?.discount_description">
            <template #value>
              <span class="discount-amount">-¥{{ order.venue_discount_amount }}</span>
            </template>
          </van-cell>
          <van-cell v-if="order.discount_amount > 0" title="优惠券" :label="order.coupon_snapshot?.name">
            <template #value>
              <span class="discount-amount">-¥{{ order.discount_amount }}</span>
            </template>
          </van-cell>
          <van-cell title="实付金额">
            <template #value>
              <span class="total-amount">¥{{ order.total_amount }}</span>
            </template>
          </van-cell>
        </van-cell-group>
      </div>

      <!-- 关联售后工单 -->
      <div v-if="order.after_sale_tickets?.length > 0" class="tickets-section">
        <van-cell-group inset>
          <div class="tickets-header">售后工单</div>
          <div class="ticket-list">
            <div
              v-for="ticket in order.after_sale_tickets"
              :key="ticket.id"
              class="ticket-item"
              @click="goToTicketDetail(ticket.ticket_no)"
            >
              <div class="ticket-info">
                <div class="ticket-tags">
                  <van-tag :type="getTicketTypeColor(ticket.request_type)" size="medium">
                    {{ ticket.request_type_text }}
                  </van-tag>
                  <van-tag :type="getTicketStatusColor(ticket.status)" size="medium" plain>
                    {{ ticket.status_text }}
                  </van-tag>
                </div>
                <div class="ticket-time">{{ ticket.created_at }}</div>
              </div>
            </div>
          </div>
        </van-cell-group>
      </div>

      <!-- 底部操作 -->
      <div v-if="showActions" class="action-section">
        <van-button v-if="order.status === 'pending_payment'" type="danger" :loading="paying" @click="handlePay">
          去支付
        </van-button>
        <van-button v-if="order.status === 'paid' && canApplyAfterSale" type="warning" @click="handleAfterSale">
          申请售后
        </van-button>
        <van-button v-if="order.status === 'shipped'" type="primary" @click="handleReceive">
          确认收货
        </van-button>
        <van-button v-if="order.status === 'shipped' && canApplyAfterSale" type="warning" plain @click="handleAfterSale">
          申请售后
        </van-button>
        <van-button v-if="canCancel" plain @click="handleCancel">
          取消订单
        </van-button>
      </div>
    </template>

    <!-- 订单不存在 -->
    <van-empty v-else description="订单不存在" />
    </div>

    <!-- 支付密码弹窗 -->
    <PaymentPasswordInput
      v-model:show="showPasswordPopup"
      :amount="order?.total_amount"
      @confirm="handlePasswordConfirm"
      @cancel="handlePasswordPopupClose"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import orderApi from '@/api/order'
import PaymentPasswordInput from '@/components/PaymentPasswordInput.vue'
import type { Order, OrderStatus } from '@/types'
import { getOrderStatusIcon } from '@/constants/order'

const route = useRoute()
const router = useRouter()

const orderNo = computed(() => route.params.orderNo as string)

const loading = ref(true)
const order = ref<Order | null>(null)

// 展开的包裹ID列表
const expandedShipments = ref<number[]>([])

// 切换包裹展开状态
const toggleShipment = (shipmentId: number) => {
  const index = expandedShipments.value.indexOf(shipmentId)
  if (index > -1) {
    expandedShipments.value.splice(index, 1)
  } else {
    expandedShipments.value.push(shipmentId)
  }
}

// 获取包裹状态对应的 tag 类型
const getShipmentStatusType = (status: string) => {
  switch (status) {
    case 'signed':
      return 'success'
    case 'abnormal':
      return 'danger'
    default:
      return 'primary'
  }
}

// 返回上一页
const goBack = () => {
  router.back()
}

const getStatusIcon = (status: OrderStatus) => getOrderStatusIcon(status)

// 判断商品是否有任何优惠
const hasDiscount = (item: any) => {
  return item.on_promotion || item.venue_discount > 0
}

// 格式化规格信息
const formatSpecs = (specs: any): string[] => {
  if (!specs) return []
  if (typeof specs === 'string') return [specs]
  if (typeof specs === 'object') {
    return Object.entries(specs).map(([k, v]) => `${k}: ${v}`)
  }
  return []
}

// 获取商品显示价格（促销价 - 会场折扣，不含优惠券）
const getItemPrice = (item: any) => {
  const basePrice = item.total_price || (item.unit_price * item.quantity)
  const venueDiscount = item.venue_discount || 0
  return (basePrice - venueDiscount).toFixed(2)
}

// 获取商品原价总计（用于划线价）
const getOriginalTotal = (item: any) => {
  // 优先使用 original_price（商品原价），否则用 unit_price * quantity
  return item.original_price || (item.unit_price * item.quantity)
}

// 按会场分组商品
interface ItemGroup {
  venue_no: string | null
  venue_name: string
  discount_description: string
  items: any[]
  subtotal: number
  total_venue_discount: number
}

const groupedItems = computed<ItemGroup[]>(() => {
  if (!order.value?.items) return []
  
  const groups: Record<string, ItemGroup> = {}
  const noVenueItems: any[] = []
  
  for (const item of order.value.items) {
    if (item.venue_no) {
      if (!groups[item.venue_no]) {
        // 从 venue_discount_snapshot 获取会场信息
        const snapshot = item.venue_discount_snapshot
        groups[item.venue_no] = {
          venue_no: item.venue_no,
          venue_name: snapshot?.venue_name || '活动会场',
          discount_description: snapshot?.discount_description || '',
          items: [],
          subtotal: 0,
          total_venue_discount: 0
        }
      }
      groups[item.venue_no].items.push(item)
      groups[item.venue_no].subtotal += parseFloat(getItemPrice(item))
      groups[item.venue_no].total_venue_discount += item.venue_discount || 0
    } else {
      noVenueItems.push(item)
    }
  }
  
  // 先返回会场分组，再返回非会场商品
  const result: ItemGroup[] = Object.values(groups)
  if (noVenueItems.length > 0) {
    result.push({
      venue_no: null,
      venue_name: '',
      discount_description: '',
      items: noVenueItems,
      subtotal: noVenueItems.reduce((sum, item) => sum + parseFloat(getItemPrice(item)), 0),
      total_venue_discount: 0
    })
  }
  
  return result
})

const showActions = computed(() => {
  return ['pending_payment', 'paid', 'shipped'].includes(order.value?.status as string)
})

const canCancel = computed(() => {
  return order.value?.status === 'pending_payment'
})

// 判断是否有未完结的售后工单
const hasUnfinishedAfterSale = computed(() => {
  if (!order.value?.after_sale_tickets?.length) return false
  const terminalStatuses = ['closed', 'cancelled', 'rejected']
  return order.value.after_sale_tickets.some((t: any) => !terminalStatuses.includes(t.status))
})

// 是否可以申请售后（15天内且无未完结工单）
const canApplyAfterSale = computed(() => {
  if (!order.value) return false
  
  // 只有已支付、已发货、已收货、已完成的订单可以申请售后
  const allowedStatuses = ['paid', 'shipped', 'received', 'completed']
  if (!allowedStatuses.includes(order.value.status)) return false
  
  // 如果有未完结的售后工单，不允许再次申请
  if (hasUnfinishedAfterSale.value) return false
  
  // 如果已完成超过 15 天，不允许申请售后
  if (order.value.status === 'completed' && order.value.completed_at) {
    const completedDate = new Date(order.value.completed_at)
    const now = new Date()
    const diffDays = (now.getTime() - completedDate.getTime()) / (1000 * 60 * 60 * 24)
    if (diffDays > 15) return false
  }
  
  return true
})

const paying = ref(false)
const showPasswordPopup = ref(false)

// 去支付（禄鸣支付）
const handlePay = () => {
  showPasswordPopup.value = true
}

// 关闭密码弹窗
const handlePasswordPopupClose = () => {
  showPasswordPopup.value = false
}

// 密码输入完成，提交支付
const handlePasswordConfirm = async (password: string) => {
  showPasswordPopup.value = false
  paying.value = true
  
  try {
    const response = await orderApi.pay(orderNo.value, password)
    
    if (response.data.success) {
      // 跳转到支付成功页
      router.replace({ 
        name: 'payment-success', 
        query: { 
          orderNo: orderNo.value,
          amount: order.value?.total_amount?.toString() || '0'
        } 
      })
    }
    // 业务错误由响应拦截器统一处理
  } catch (error) {
    console.error('支付失败:', error)
    // HTTP 错误由响应拦截器统一处理
  } finally {
    paying.value = false
  }
}

// 确认收货
const handleReceive = async () => {
  try {
    await showConfirmDialog({
      title: '确认收货',
      message: '确认已收到商品？',
    })
    await orderApi.receive(orderNo.value)
    showToast('已确认收货')
    loadOrder()
  } catch {
    // 取消
  }
}

// 取消订单
const handleCancel = async () => {
  try {
    await showConfirmDialog({
      title: '取消订单',
      message: '确定要取消该订单吗？',
    })
    await orderApi.cancel(orderNo.value)
    showToast('订单已取消')
    loadOrder()
  } catch {
    // 取消
  }
}

// 申请售后
const handleAfterSale = () => {
  router.push({ name: 'after-sale-apply', query: { orderNo: orderNo.value } })
}

// 跳转到售后工单详情
const goToTicketDetail = (ticketNo: string) => {
  router.push({ name: 'after-sale-detail', params: { ticketNo } })
}

// 获取售后类型颜色
const getTicketTypeColor = (type: string) => {
  switch (type) {
    case 'refund_only':
      return 'warning'
    case 'return_refund':
      return 'primary'
    default:
      return 'default'
  }
}

// 获取售后状态颜色
const getTicketStatusColor = (status: string) => {
  switch (status) {
    case 'pending':
      return 'warning'
    case 'processing':
      return 'primary'
    case 'approved':
    case 'refunded':
      return 'success'
    case 'rejected':
    case 'cancelled':
      return 'default'
    default:
      return 'default'
  }
}

// 加载订单详情
const loadOrder = async () => {
  loading.value = true
  try {
    const response = await orderApi.getDetail(orderNo.value)
    if (response.data.success) {
      order.value = response.data.data.order
      // 自动展开第一个包裹
      if (order.value?.shipments?.length) {
        expandedShipments.value = [order.value.shipments[0].id]
      }
    }
  } catch (error) {
    console.error('加载订单详情失败:', error)
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  loadOrder()
})
</script>

<style scoped lang="scss">
.order-detail-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
  /* 给底部操作栏留空间（含安全区域） */
  padding-bottom: calc(70px + constant(safe-area-inset-bottom));
  padding-bottom: calc(70px + env(safe-area-inset-bottom));
}

.loading-section {
  display: flex;
  justify-content: center;
  align-items: center;
  height: 200px;
}

.status-section {
  padding: 24px;
  color: #fff;
  display: flex;
  align-items: center;
  
  &.pending_payment {
    background: linear-gradient(135deg, #ee0a24 0%, #ff6034 100%);
  }
  
  &.paid,
  &.shipped {
    background: linear-gradient(135deg, #1989fa 0%, #0076e4 100%);
  }
  
  &.received,
  &.completed {
    background: linear-gradient(135deg, #07c160 0%, #06ae56 100%);
  }
  
  &.cancelled {
    background: linear-gradient(135deg, #969799 0%, #646566 100%);
  }
  
  .status-icon {
    font-size: 32px;
    margin-right: 12px;
  }
  
  .status-text {
    font-size: 18px;
    font-weight: 500;
  }
}

.address-section {
  display: flex;
  padding: 12px;
  background-color: #fff;
  margin: 12px;
  border-radius: 8px;
  
  .address-icon {
    font-size: 20px;
    color: var(--primary-color);
    margin-right: 12px;
    margin-top: 2px;
  }
  
  .address-info {
    flex: 1;
    
    .address-name {
      font-size: 14px;
      font-weight: 500;
      margin-bottom: 4px;
      
      .address-phone {
        font-weight: normal;
        margin-left: 8px;
      }
    }
    
    .address-detail {
      font-size: 13px;
      color: var(--text-color-secondary);
    }
  }
}

// 会场分组样式
.venue-section {
  margin: 12px;
  background-color: #fff;
  border-radius: 8px;
  overflow: hidden;
  
  .venue-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 10px 12px;
    background: linear-gradient(135deg, #fff7e6 0%, #fff 100%);
    border-bottom: 1px solid #ffe8c4;
    
    .venue-info {
      display: flex;
      align-items: center;
      
      .venue-icon {
        font-size: 16px;
        color: #ff976a;
        margin-right: 6px;
      }
      
      .venue-name {
        font-size: 14px;
        font-weight: 500;
        color: #ed6a0c;
      }
    }
    
    .venue-discount {
      font-size: 12px;
    }
  }
  
  .products-section {
    margin: 0;
    border-radius: 0;
  }
  
  .venue-subtotal {
    display: flex;
    justify-content: flex-end;
    align-items: center;
    padding: 10px 12px;
    font-size: 13px;
    color: var(--text-color-secondary);
    border-top: 1px solid var(--border-color);
    background-color: #fafafa;
    
    .subtotal-price {
      font-size: 14px;
      font-weight: 500;
      color: var(--danger-color);
      margin-left: 4px;
    }
    
    .subtotal-discount {
      font-size: 12px;
      color: #ff976a;
      margin-left: 8px;
    }
  }
}

.products-section {
  background-color: #fff;
  margin: 12px;
  border-radius: 8px;
  padding: 12px;
}

.product-item {
  display: flex;
  margin-bottom: 12px;
  
  &:last-child {
    margin-bottom: 0;
  }
  
  .product-image {
    width: 80px;
    height: 80px;
    border-radius: 4px;
    flex-shrink: 0;
    margin-right: 12px;
  }
  
  .product-info {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    
    .product-name {
      font-size: 14px;
      font-weight: 500;
      margin-bottom: 4px;
      color: var(--text-color);
    }
    
    .product-sku {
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
    
    .product-bottom {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-top: auto;
      
      .product-price {
        font-size: 14px;
        color: var(--danger-color);
        font-weight: 500;
      }
      
      .product-quantity {
        font-size: 12px;
        color: var(--text-color-secondary);
      }
    }
  }
}

.text-ellipsis-2 {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

// 物流信息区域
.logistics-section {
  margin: 12px;
  background-color: #fff;
  border-radius: 8px;
  overflow: hidden;
  
  .section-header {
    display: flex;
    align-items: center;
    padding: 12px;
    border-bottom: 1px solid var(--border-color);
    
    .section-icon {
      font-size: 18px;
      color: var(--primary-color);
      margin-right: 8px;
    }
    
    .section-title {
      font-size: 14px;
      font-weight: 500;
      color: var(--text-color);
      flex: 1;
    }
  }
  
  .shipment-card {
    border-bottom: 1px solid #f5f5f5;
    
    &:last-child {
      border-bottom: none;
    }
  }
  
  .shipment-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 12px;
    cursor: pointer;
    
    &:active {
      background-color: #f7f8fa;
    }
    
    .shipment-info {
      flex: 1;
      min-width: 0;
      
      .shipment-title {
        font-size: 14px;
        font-weight: 500;
        color: var(--text-color);
        margin-bottom: 4px;
        
        .shipment-remark {
          font-weight: normal;
          color: var(--text-color-secondary);
        }
      }
      
      .shipment-company {
        font-size: 13px;
        color: var(--text-color);
        margin-bottom: 2px;
      }
      
      .shipment-no {
        font-size: 12px;
        color: var(--text-color-secondary);
      }
    }
    
    .shipment-status {
      display: flex;
      align-items: center;
      gap: 8px;
      
      .expand-icon {
        font-size: 14px;
        color: var(--text-color-secondary);
      }
    }
  }
  
  .tracking-timeline {
    padding: 0 12px 12px;
    background-color: #fafafa;
    
    .no-tracking {
      padding: 16px 0;
      text-align: center;
      font-size: 13px;
      color: var(--text-color-secondary);
    }
    
    :deep(.van-steps) {
      padding: 12px 0;
      background-color: transparent;
    }
    
    :deep(.van-step__circle-container) {
      background-color: #fafafa;
    }
    
    .tracking-item {
      .tracking-time {
        font-size: 12px;
        color: var(--text-color-secondary);
        margin-bottom: 4px;
      }
      
      .tracking-content {
        font-size: 13px;
        color: var(--text-color);
        line-height: 1.5;
      }
    }
  }
}

.info-section,
.amount-section {
  margin: 12px;
}

// 售后工单区域
.tickets-section {
  margin: 12px;
  
  .tickets-header {
    padding: 12px 16px;
    font-size: 14px;
    font-weight: 500;
    color: var(--text-color);
  }
  
  .ticket-list {
    padding: 0;
  }
  
  .ticket-item {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 12px 16px;
    border-top: 1px solid #f5f5f5;
    cursor: pointer;
    
    &:active {
      background-color: #f7f8fa;
    }
    
    .ticket-info {
      flex: 1;
      
      .ticket-tags {
        display: flex;
        align-items: center;
        gap: 8px;
        margin-bottom: 6px;
      }
      
      .ticket-time {
        font-size: 12px;
        color: var(--text-color-secondary);
      }
    }
  }
}

.total-amount {
  color: var(--danger-color);
  font-weight: 500;
}

.discount-amount {
  color: var(--success-color);
  font-weight: 500;
}

.action-section {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  padding: 12px;
  /* iOS 安全区域适配 */
  padding-bottom: calc(12px + constant(safe-area-inset-bottom));
  padding-bottom: calc(12px + env(safe-area-inset-bottom));
  background-color: #fff;
  display: flex;
  justify-content: flex-end;
  gap: 12px;
  box-shadow: 0 -2px 10px rgba(0, 0, 0, 0.05);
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
