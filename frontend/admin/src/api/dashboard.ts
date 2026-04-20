import api from './index'

export interface DashboardStats {
  total_merchants: number
  total_merchant_users: number
  active_products: number
  pending_products: number
  banned_products: number
  total_categories: number
  total_orders: number
  total_tickets: number
  total_customers: number
}

export interface DashboardTicket {
  id: number
  ticket_no: string
  order_no: string
  request_type: string
  request_type_text?: string
  status: string
  status_text?: string
  created_at: string
}

export interface DashboardProduct {
  id: number
  name: string
  price: number
  created_at: string
}

export interface DashboardResponse {
  success: boolean
  message: string
  data: {
    stats: DashboardStats
    recent_tickets?: DashboardTicket[]
    pending_products?: DashboardProduct[]
  }
}

export function getDashboard() {
  return api.get<DashboardResponse>('/dashboard')
}

export default {
  getDashboard
}
