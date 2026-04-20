// 商品相关类型
export interface ProductCommission {
  type: 'fixed' | 'percent'
  value: number
  estimated: number
}

export interface Product {
  id: string
  name: string
  title: string
  price: number
  original_price?: number
  price_range?: {
    min: number
    max: number
  }
  image: string
  images?: string[]
  tags?: string[]
  stock: number
  status: string
  description?: string
  spec_options?: SpecOption[]
  skus?: Sku[]
  merchant_code: string
  merchant_name: string
  // 促销相关
  on_promotion?: boolean
  min_promotion_price?: number
  min_effective_price?: number
  promotion_tag?: string
  discount_rate?: number
  // 分销佣金（仅分销商可见）
  commission?: ProductCommission | null
}

export interface SpecOption {
  name: string
  values: string[]
}

export interface Sku {
  id: string
  specs: Record<string, string>
  price: number
  stock: number
  image?: string
  original_price?: number
  is_default?: boolean  // 是否默认选中
  // 促销相关
  promotion_price?: number
  promotion_start?: string
  promotion_end?: string
  on_promotion?: boolean
  effective_price?: number
  discount_rate?: number
}

// 分类相关类型
export interface Category {
  id: string
  name: string
  path: string
  icon?: string
  children?: Category[]
}

// 地址相关类型
export interface Address {
  id: number
  name: string
  phone: string
  province: string
  city: string
  district: string
  detail: string
  full_address?: string
  is_default: boolean
}

// 订单相关类型
export type OrderStatus = 
  | 'pending_payment'
  | 'paid'
  | 'shipped'
  | 'received'
  | 'completed'
  | 'cancelled'

export interface OrderItem {
  id: number
  product_id: string
  product_name: string
  product_title?: string
  product_image: string
  sku_specs?: string
  unit_price: number
  quantity: number
  subtotal: number
  // 会场折扣相关
  venue_no?: string
  venue_discount?: number
  venue_discount_snapshot?: {
    id: number
    name: string
    venue_name?: string
    discount_rate: number
    discount_description?: string
  }
}

// 售后工单简要信息（用于订单列表和详情）
export interface AfterSaleTicketBrief {
  id: number
  ticket_no: string
  request_type: 'refund_only' | 'return_refund'
  request_type_text?: string
  status: 'pending' | 'processing' | 'approved' | 'rejected' | 'refunded' | 'cancelled' | 'pending_return'
  status_text?: string
  request_amount?: number
  refund_amount?: number
  created_at?: string
}

// 物流跟踪记录
export interface TrackingRecord {
  time: string
  context: string
  ftime?: string
  areaCode?: string
  areaName?: string
  status?: string
}

// 包裹物流信息
export interface Shipment {
  id: number
  shipping_company: string
  shipping_company_name: string
  shipping_no: string
  status: 'in_transit' | 'signed' | 'abnormal'
  status_text: string
  remark?: string
  shipped_at?: string
  signed_at?: string
  tracking_data?: {
    data?: TrackingRecord[]
    state?: string
    ischeck?: string
    com?: string
    nu?: string
  }
}

export interface Order {
  id: number
  order_no: string
  status: OrderStatus
  status_text?: string
  product_amount: number
  shipping_fee: number
  total_amount: number
  shipping_address: Address
  items: OrderItem[]
  payment_method?: string
  tracking_no?: string
  created_at: string
  paid_at?: string
  shipped_at?: string
  received_at?: string
  completed_at?: string
  remark?: string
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
  total_quantity?: number
  // 物流信息
  shipments_status?: string
  shipments?: Shipment[]
  // 关联售后工单
  after_sale_tickets?: AfterSaleTicketBrief[]
}

// 轮播图
export interface Banner {
  id: string
  image: string
  link?: string
}

// 用户相关
export interface User {
  id: number
  email: string
  phone: string
  name: string
  avatar?: string
}

// API 响应类型
export interface ApiResponse<T> {
  success: boolean
  message?: string
  data: T
  meta?: {
    pagination?: {
      page: number
      per_page: number
      total: number
      total_pages: number
    }
  }
}
