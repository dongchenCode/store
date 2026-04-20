import type { OrderStatus } from '@/types'

// 有效的订单状态列表（用于验证）
export const VALID_ORDER_STATUSES: OrderStatus[] = [
  'pending_payment',
  'paid',
  'shipped',
  'received',
  'completed',
  'cancelled',
]

// 订单状态图标映射
export const ORDER_STATUS_ICON: Record<OrderStatus, string> = {
  pending_payment: 'clock-o',
  paid: 'logistics',
  shipped: 'send-gift-o',
  received: 'certificate',
  completed: 'passed',
  cancelled: 'close',
}

// 订单状态颜色映射
export const ORDER_STATUS_COLOR: Record<OrderStatus, string> = {
  pending_payment: '#ee0a24',
  paid: '#1989fa',
  shipped: '#1989fa',
  received: '#07c160',
  completed: '#07c160',
  cancelled: '#969799',
}

// 获取订单状态图标
export const getOrderStatusIcon = (status: OrderStatus): string => {
  return ORDER_STATUS_ICON[status] || 'info-o'
}

// 获取订单状态颜色
export const getOrderStatusColor = (status: OrderStatus): string => {
  return ORDER_STATUS_COLOR[status] || '#969799'
}

// 检查状态是否有效
export const isValidOrderStatus = (status: string): status is OrderStatus => {
  return VALID_ORDER_STATUSES.includes(status as OrderStatus)
}
