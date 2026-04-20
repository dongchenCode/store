import api from './index'

export interface MerchantCustomer {
  id: string  // user_no
  user_id?: number  // 实际用户ID
  user_no: string
  name: string
  nickname: string | null
  email: string
  phone: string | null
  image: string | null
  status: string
  orders_count: number
  total_amount: number
  last_order_at: string | null
  created_at: string
  first_order_at?: string
  addresses?: Address[]
  is_distributor?: boolean
}

export interface Address {
  id: number
  name: string
  phone: string
  province: string
  city: string
  district: string
  address: string
  full_address: string
  is_default: boolean
}

export interface CustomerOrder {
  id: number
  order_no: string
  status: string
  status_text?: string
  total_amount: number
  items_count: number
  created_at: string
}

export interface CustomerListParams {
  page?: number
  per_page?: number
  keyword?: string
}

export interface CustomerListResponse {
  success: boolean
  data: {
    customers: MerchantCustomer[]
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

export interface CustomerResponse {
  success: boolean
  data: {
    customer: MerchantCustomer
  }
}

export interface CustomerOrdersResponse {
  success: boolean
  data: {
    orders: CustomerOrder[]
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

// 客户优惠券
export interface CustomerCoupon {
  id: number
  user_coupon_no: string
  status: 'unused' | 'used' | 'expired' | 'locked'
  status_text?: string
  valid_from: string
  valid_until: string
  used_at: string | null
  created_at: string
  coupon: {
    id: number
    name: string
    coupon_type: 'amount_off' | 'percentage_off' | 'fixed_amount' | 'shipping_free'
    discount_amount: number | null
    discount_rate: number | null
    min_amount: number | null
    max_discount: number | null
  }
  order: {
    id: number
    order_no: string
    total_amount: number
    created_at: string
  } | null
}

export interface CustomerCouponsResponse {
  success: boolean
  data: {
    user_coupons: CustomerCoupon[]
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

export const customerApi = {
  list(params?: CustomerListParams) {
    return api.get<CustomerListResponse>('/customers', { params })
  },

  get(userNo: string) {
    return api.get<CustomerResponse>(`/customers/${userNo}`)
  },

  getOrders(userNo: string, params?: { page?: number; per_page?: number }) {
    return api.get<CustomerOrdersResponse>(`/customers/${userNo}/orders`, { params })
  },

  getCoupons(userNo: string, params?: { page?: number; per_page?: number; status?: string }) {
    return api.get<CustomerCouponsResponse>(`/customers/${userNo}/coupons`, { params })
  },

  upgradeToDistributor(userNo: string) {
    return api.post<{ success: boolean; message: string }>(`/customers/${userNo}/upgrade_to_distributor`)
  }
}

export default customerApi
