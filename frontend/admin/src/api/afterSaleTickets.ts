import api from './index'

// 类型定义
export interface ShipmentInfo {
  tracking_number: string
  shipping_company: string
  shipping_company_name?: string
  returned_at?: string
  shipped_at?: string
  tracking_state?: string
  tracking_data?: {
    state?: string
    state_text?: string
    data?: Array<{ time: string; ftime: string; context: string }>
    updated_at?: string
  }
}

export interface AfterSaleTicket {
  id: number
  ticket_no: string
  request_type: string
  request_type_text?: string
  status: string
  status_text?: string
  description: string
  reason?: string  // 用户申请原因（与 description 相同）
  images: string[]
  request_amount?: number | null  // 用户申请金额
  refund_amount: number | null
  resolution_type: string | null
  resolution_type_text?: string
  resolution_note: string | null
  reject_reason?: string | null  // 拒绝原因
  close_reason?: string | null   // 关闭原因
  created_at: string
  handled_at: string | null
  closed_at: string | null
  creator_type?: string  // 创建者类型
  order: {
    id: number
    order_no: string
    total_amount: number
    product_amount?: number
    shipping_fee?: number
    status: string
    status_text?: string
    shipping_address?: Record<string, any>
    created_at?: string
  }
  user: {
    id: number
    name: string
    phone: string
  }
  merchant: {
    id: number
    name: string
  }
  initiator_type: string
  initiator_id: number | null
  initiator_name: string
  handler_type: string | null
  handler_id: number | null
  handler_name: string | null
  logs?: AfterSaleTicketLog[]
  return_info?: ShipmentInfo
  exchange_info?: ShipmentInfo
}

export interface AfterSaleTicketLog {
  id: number
  operator_type: string
  operator_name: string
  action: string
  action_text: string
  content: string | null
  remark?: string | null  // 备注（与 content 相同）
  images: string[]
  metadata: Record<string, any>
  created_at: string
}

export interface AfterSaleTicketListParams {
  page?: number
  per_page?: number
  status?: string
  request_type?: string
  order_no?: string
  ticket_no?: string
  merchant_id?: number
}

export interface CreateTicketParams {
  order_id: number
  request_type: string
  reason: string
  request_amount?: number
  images?: string[]
}

// API 方法
export function getAfterSaleTickets(params: AfterSaleTicketListParams = {}) {
  return api.get('/after_sale_tickets', { params })
}

export function getAfterSaleTicket(ticketNo: string) {
  return api.get(`/after_sale_tickets/${ticketNo}`)
}

export function createAfterSaleTicket(data: CreateTicketParams) {
  return api.post('/after_sale_tickets', data)
}

export function acceptTicket(ticketNo: string, note?: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/accept`, { note })
}

export function approveReturnTicket(ticketNo: string, note?: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/approve_return`, { note })
}

export function confirmReturnTicket(ticketNo: string, note?: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/confirm_return`, { note })
}

export function refundTicket(ticketNo: string, amount: number, note?: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/refund`, { amount, note })
}

export function exchangeTicket(ticketNo: string, params: { shipping_company: string; tracking_number: string; note?: string }) {
  return api.post(`/after_sale_tickets/${ticketNo}/exchange`, params)
}

export function reshipTicket(ticketNo: string, note?: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/reship`, { note })
}

export function rejectTicket(ticketNo: string, note: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/reject`, { note })
}

export function closeTicket(ticketNo: string, note?: string, orderStatus?: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/close`, { note, order_status: orderStatus })
}

export function cancelTicket(ticketNo: string, note?: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/cancel`, { note })
}

export function refreshTracking(ticketNo: string) {
  return api.post(`/after_sale_tickets/${ticketNo}/refresh_tracking`)
}

export function commentTicket(ticketNo: string, content: string, images?: string[]) {
  return api.post(`/after_sale_tickets/${ticketNo}/comment`, { content, images })
}
