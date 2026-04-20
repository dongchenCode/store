import api from './index'

export interface CreateAfterSaleParams {
  order_no: string
  request_type: string
  description: string
  request_amount?: number
  images?: string[]
}

export interface SubmitReturnParams {
  tracking_number: string
  shipping_company: string
}

export default {
  // 售后工单列表
  list(page = 1, status?: string) {
    return api.get('/after_sale_tickets', {
      params: { page, status, per_page: 10 }
    })
  },

  // 工单详情
  getDetail(ticketNo: string) {
    return api.get(`/after_sale_tickets/${ticketNo}`)
  },

  // 创建售后工单
  create(data: CreateAfterSaleParams) {
    return api.post('/after_sale_tickets', data)
  },

  // 取消售后
  cancel(ticketNo: string) {
    return api.put(`/after_sale_tickets/${ticketNo}/cancel`)
  },

  // 提交退货物流
  submitReturn(ticketNo: string, data: SubmitReturnParams) {
    return api.put(`/after_sale_tickets/${ticketNo}/submit_return`, data)
  }
}
