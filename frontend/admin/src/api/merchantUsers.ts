import api from './index'

export interface MerchantUser {
  id: number
  name: string
  email: string
  phone: string | null
  avatar: string | null
  status: string
  trusted: boolean
  sign_in_count: number
  last_sign_in_at: string | null
  created_at: string
  updated_at: string
  merchants: {
    id: number
    code: string
    name: string
    status: string
    is_primary: boolean
  }[]
}

export interface MerchantUserListParams {
  page?: number
  per_page?: number
  keyword?: string
  status?: string
  merchant_id?: number
}

export interface MerchantUserListResponse {
  success: boolean
  data: {
    merchant_users: MerchantUser[]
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

export interface MerchantUserResponse {
  success: boolean
  data: {
    merchant_user: MerchantUser
  }
}

export interface CreateMerchantUserParams {
  name: string
  email: string
  phone?: string
  password?: string
  merchant_ids?: number[]
}

export const merchantUserApi = {
  list(params?: MerchantUserListParams) {
    return api.get<MerchantUserListResponse>('/merchant_users', { params })
  },

  get(id: number) {
    return api.get<MerchantUserResponse>(`/merchant_users/${id}`)
  },

  create(data: CreateMerchantUserParams) {
    return api.post<MerchantUserResponse>('/merchant_users', {
      merchant_user: data,
      merchant_ids: data.merchant_ids,
    })
  },

  update(id: number, data: Partial<CreateMerchantUserParams>) {
    return api.patch<MerchantUserResponse>(`/merchant_users/${id}`, {
      merchant_user: data,
      merchant_ids: data.merchant_ids,
    })
  },

  delete(id: number) {
    return api.delete(`/merchant_users/${id}`)
  },

  toggleStatus(id: number) {
    return api.post<MerchantUserResponse>(`/merchant_users/${id}/toggle_status`)
  },

  removeMerchant(userId: number, merchantId: number) {
    return api.delete<MerchantUserResponse>(`/merchant_users/${userId}/merchants/${merchantId}`)
  },

  setPrimaryMerchant(userId: number, merchantId: number) {
    return api.post<MerchantUserResponse>(`/merchant_users/${userId}/merchants/${merchantId}/set_primary`)
  },
}
