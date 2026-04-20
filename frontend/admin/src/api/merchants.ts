import api from './index'

export interface MerchantAdmin {
  id: number
  name: string
  email: string
}

export interface Merchant {
  id: number
  code: string
  name: string
  status: string
  contact_name: string | null
  contact_phone: string | null
  contact_email: string | null
  address: string | null
  description: string | null
  logo: string | null
  created_at: string
  updated_at: string
  admins: MerchantAdmin[]
}

export interface MerchantListParams {
  page?: number
  per_page?: number
  keyword?: string
  status?: string
}

export interface MerchantListResponse {
  success: boolean
  data: {
    merchants: Merchant[]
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

export interface MerchantResponse {
  success: boolean
  data: {
    merchant: Merchant
  }
}

export interface CreateMerchantParams {
  name: string
  contact_name?: string
  contact_phone?: string
  contact_email?: string
  address?: string
  description?: string
  logo?: string
}

export const merchantApi = {
  list(params?: MerchantListParams) {
    return api.get<MerchantListResponse>('/merchants', { params })
  },

  get(id: number) {
    return api.get<MerchantResponse>(`/merchants/${id}`)
  },

  create(data: CreateMerchantParams) {
    return api.post<MerchantResponse>('/merchants', { merchant: data })
  },

  update(id: number, data: Partial<CreateMerchantParams>) {
    return api.patch<MerchantResponse>(`/merchants/${id}`, { merchant: data })
  },

  delete(id: number) {
    return api.delete(`/merchants/${id}`)
  },

  toggleStatus(id: number) {
    return api.post<MerchantResponse>(`/merchants/${id}/toggle_status`)
  },

  addAdmin(merchantId: number, userIds: number[]) {
    return api.post<MerchantResponse>(`/merchants/${merchantId}/add_admin`, { user_ids: userIds })
  },
}
