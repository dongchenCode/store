import api from './index'

export interface CustomerServiceLink {
  id: number
  name: string
  url: string
  status: 'active' | 'inactive'
  position: number
  created_at: string
  updated_at: string
}

export interface CustomerServiceLinkParams {
  name: string
  url: string
  status?: 'active' | 'inactive'
  position?: number
}

export interface CustomerServiceLinksResponse {
  success: boolean
  message: string
  data: {
    links: CustomerServiceLink[]
  }
}

export interface CustomerServiceLinkResponse {
  success: boolean
  message: string
  data: {
    link: CustomerServiceLink
  }
}

export const customerServiceApi = {
  // 获取列表
  list(params?: { status?: string }) {
    return api.get<CustomerServiceLinksResponse>('/customer_service_links', { params })
  },

  // 获取详情
  get(id: number) {
    return api.get<CustomerServiceLinkResponse>(`/customer_service_links/${id}`)
  },

  // 创建
  create(data: CustomerServiceLinkParams) {
    return api.post<CustomerServiceLinkResponse>('/customer_service_links', { customer_service_link: data })
  },

  // 更新
  update(id: number, data: Partial<CustomerServiceLinkParams>) {
    return api.put<CustomerServiceLinkResponse>(`/customer_service_links/${id}`, { customer_service_link: data })
  },

  // 删除
  delete(id: number) {
    return api.delete(`/customer_service_links/${id}`)
  },

  // 重新排序
  reorder(ids: number[]) {
    return api.post('/customer_service_links/reorder', { ids })
  },
}

export default customerServiceApi
