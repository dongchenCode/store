import api from './index'

export interface User {
  id: number
  email: string
  phone: string | null
  name: string
  status: string
  created_at: string
  updated_at?: string
}

export interface Address {
  id: number
  name: string
  phone: string
  province: string
  city: string
  district: string
  address: string
  postal_code: string | null
  full_address: string
  is_default: boolean
}

export interface UserListParams {
  page?: number
  per_page?: number
  keyword?: string
  status?: string
}

export interface UserListResponse {
  success: boolean
  data: {
    users: User[]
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

export interface UserResponse {
  success: boolean
  data: {
    user: User
  }
}

export interface AddressListResponse {
  success: boolean
  data: {
    addresses: Address[]
  }
}

export const usersApi = {
  // 获取用户列表
  list(params?: UserListParams) {
    return api.get<UserListResponse>('/users', { params })
  },

  // 获取用户详情
  get(id: number) {
    return api.get<UserResponse>(`/users/${id}`)
  },

  // 获取用户收货地址
  getAddresses(id: number) {
    return api.get<AddressListResponse>(`/users/${id}/addresses`)
  }
}

export default usersApi
