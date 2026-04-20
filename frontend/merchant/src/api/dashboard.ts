import api from './index'

export interface DashboardStats {
  total_products: number
  active_products: number
  pending_shipment_orders: number
  total_customers: number
  total_orders: number
  total_tickets: number
}

export interface EmbedConfig {
  secret_key: string | null
  h5_base_url: string | null
}

export interface DashboardProduct {
  id: string
  name: string
  price_range: {
    min: number
    max: number
  }
  stock: number
  status: string
  status_text?: string
  images: string[]
  created_at: string
}

export interface DashboardTicket {
  id: number
  ticket_no: string
  request_type: string
  request_type_text?: string
  status: string
  status_text?: string
  description: string
  created_at: string
  order: {
    order_no: string
    total_amount: number
  }
  user: {
    name: string
    phone: string
  }
}

export interface DashboardResponse {
  success: boolean
  message: string
  data: {
    stats: DashboardStats
    embed_config: EmbedConfig
    recent_products: DashboardProduct[]
    pending_tickets: DashboardTicket[]
  }
}

export function getDashboard() {
  return api.get<DashboardResponse>('/dashboard')
}

export default {
  getDashboard
}
