import api from './index'
import type { User, Address } from './users'

export interface OrderItem {
  id: number
  product_id: string
  product_name: string
  product_image: string | null
  product_snapshot: Record<string, any>
  sku_id: string
  sku_specs: Record<string, string>
  quantity: number
  unit_price: number
  total_price: number
  // 促销相关
  on_promotion?: boolean
  promotion_tag?: string
  original_price?: number
  discount_rate?: number
  final_price?: number
  // 优惠券相关
  coupon_discount?: number
  // 场地折扣相关
  venue_discount_snapshot?: {
    id: number
    name: string
    venue_name?: string
    discount_rate: number
    discount_description?: string
  }
}

export interface OrderAfterSaleTicket {
  id: number
  ticket_no: string
  request_type: 'refund_only' | 'refund_with_return' | 'exchange' | 'reship'
  request_type_text?: string
  status: string
  status_text?: string
  request_amount: number | null
  refund_amount: number | null
  created_at: string
  updated_at: string
}

export interface PaymentTransaction {
  id: number
  transaction_no: string
  transaction_type: string
  transaction_type_text?: string
  status: string
  status_text?: string
  amount: number
  payment_method: string
  payment_method_text?: string
  error_message?: string | null
  created_at: string
  paid_at?: string | null
}

export interface Order {
  id: number
  order_no: string
  status: 'pending_payment' | 'paid' | 'shipped' | 'received' | 'completed' | 'cancelled'
  status_text?: string
  shipping_type: 'physical' | 'virtual'
  shipping_type_text?: string
  total_amount: number
  product_amount: number
  shipping_fee: number
  remark: string | null
  user: {
    id: number
    name: string
    email?: string
    phone: string | null
  }
  merchant: {
    id: number
    name: string
    code: string
  }
  admin_user: {
    id: number
    name: string
  } | null
  shipping_address: Address | null
  shipments_status?: string
  shipments?: OrderShipment[]
  items?: OrderItem[]
  items_count?: number
  shipped_at: string | null
  completed_at: string | null
  created_at: string
  updated_at?: string
  after_sale_tickets?: OrderAfterSaleTicket[]
  // 支付交易记录
  payment_transactions?: PaymentTransaction[]
  // 商品图片列表（用于列表展示）
  item_images?: string[]
  // 折扣相关
  discount_amount?: number
  venue_discount_amount?: number
  venue_discount_snapshot?: {
    id: number
    name: string
    venue_name?: string
    discount_rate: number
    discount_description?: string
  }
  coupon_snapshot?: {
    id: number
    code: string
    name: string
    discount_type: 'fixed' | 'percent'
    discount_value: number
  }
}

export interface OrderListParams {
  page?: number
  per_page?: number
  status?: string
  merchant_id?: number
  user_id?: number
  order_no?: string
}

export interface OrderListResponse {
  success: boolean
  data: {
    orders: Order[]
  }
  meta: {
    pagination: {
      current_page: number
      per_page: number
      total_pages: number
      total_count: number
    }
  }
}

export interface OrderResponse {
  success: boolean
  data: {
    order: Order
  }
}

export interface CreateOrderParams {
  user_id: number
  merchant_id: number
  address_id?: number
  shipping_address?: Partial<Address>
  shipping_type?: 'physical' | 'virtual'
  remark?: string
  items: {
    product_id: string
    sku_id: string
    quantity: number
  }[]
}

// 物流轨迹数据
export interface ShippingTrackItem {
  time: string
  context: string
  ftime: string
  areaCode?: string
  areaName?: string
  status?: string
}

export interface ShippingTrackData {
  state: string
  state_text: string
  data: ShippingTrackItem[]
  updated_at: string
}

// 包裹信息
export interface OrderShipment {
  id: number
  shipping_company: string
  shipping_company_name: string | null
  shipping_no: string
  status: 'in_transit' | 'signed' | 'abnormal'
  status_text: string | null
  remark: string | null
  shipped_at: string | null
  signed_at: string | null
  tracking_data: ShippingTrackData | null
  created_at?: string
}

// 物流查询响应（多包裹）
export interface LogisticsResponse {
  success: boolean
  data: {
    shipments_status: string
    shipments: OrderShipment[]
  }
}

// 包裹操作参数
export interface ShipmentParams {
  shipping_company: string
  shipping_no: string
  remark?: string
}

// 包裹响应
export interface ShipmentResponse {
  success: boolean
  data: {
    shipment: OrderShipment
  }
  message?: string
}

// 包裹列表响应
export interface ShipmentsResponse {
  success: boolean
  data: {
    shipments: OrderShipment[]
  }
}

export interface ShipOrderParams {
  shipping_type?: 'physical' | 'virtual' | 'none'
  shipping_company?: string
  shipping_no?: string
  remark?: string
}

export const ordersApi = {
  // 获取订单列表
  list(params?: OrderListParams) {
    return api.get<OrderListResponse>('/orders', { params })
  },

  // 获取订单详情（使用 order_no）
  get(orderNo: string) {
    return api.get<OrderResponse>(`/orders/${orderNo}`)
  },

  // 创建订单 (代客下单)
  create(data: CreateOrderParams) {
    return api.post<OrderResponse>('/orders', data)
  },

  // 发货（使用 order_no）
  ship(orderNo: string, data: ShipOrderParams) {
    return api.post<OrderResponse>(`/orders/${orderNo}/ship`, data)
  },

  // 完成订单（使用 order_no）
  complete(orderNo: string) {
    return api.post<OrderResponse>(`/orders/${orderNo}/complete`)
  },

  // 确认收货（使用 order_no）
  receive(orderNo: string) {
    return api.post<OrderResponse>(`/orders/${orderNo}/receive`)
  },

  // 取消订单（使用 order_no）
  cancel(orderNo: string) {
    return api.post<OrderResponse>(`/orders/${orderNo}/cancel`)
  },

  // 手动修改订单状态（使用 order_no）
  updateStatus(orderNo: string, data: { status: string; shipping_type?: string; shipping_company?: string; shipping_no?: string }) {
    return api.patch<OrderResponse>(`/orders/${orderNo}/update_status`, data)
  },

  // 清空发货信息（使用 order_no）
  clearShipping(orderNo: string) {
    return api.delete<OrderResponse>(`/orders/${orderNo}/clear_shipping`)
  },

  // 查询物流信息（使用 order_no）
  logistics(orderNo: string) {
    return api.get<LogisticsResponse>(`/orders/${orderNo}/logistics`)
  },

  // ===== 包裹管理 =====

  // 获取订单包裹列表
  getShipments(orderNo: string) {
    return api.get<ShipmentsResponse>(`/orders/${orderNo}/shipments`)
  },

  // 添加包裹
  addShipment(orderNo: string, data: ShipmentParams) {
    return api.post<ShipmentResponse>(`/orders/${orderNo}/shipments`, data)
  },

  // 更新包裹
  updateShipment(orderNo: string, shipmentId: number, data: ShipmentParams) {
    return api.patch<ShipmentResponse>(`/orders/${orderNo}/shipments/${shipmentId}`, data)
  },

  // 删除包裹
  deleteShipment(orderNo: string, shipmentId: number) {
    return api.delete(`/orders/${orderNo}/shipments/${shipmentId}`)
  },

  // 刷新包裹物流
  refreshShipment(orderNo: string, shipmentId: number) {
    return api.post(`/orders/${orderNo}/shipments/${shipmentId}/refresh`)
  }
}

export default ordersApi
