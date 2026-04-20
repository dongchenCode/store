import api from './index'

export interface Customer {
  id: string  // user_no
  user_no: string
  name: string
  email: string
  phone: string | null
  image: string | null
  status: string
  orders_count: number
  sign_in_count: number
  last_sign_in_at: string | null
  created_at: string
  updated_at: string
  addresses?: Address[]
  merchant_relations?: MerchantRelation[]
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

export interface MerchantRelation {
  merchant_id: number
  merchant_name: string
  merchant_code?: string
  orders_count: number
  total_amount: number
  last_order_at: string | null
  created_at?: string
}

export interface CustomerOrder {
  id: number
  order_no: string
  status: string
  total_amount: number
  items_count: number
  merchant: {
    id: number
    name: string
  }
  created_at: string
}

export interface CustomerListParams {
  page?: number
  per_page?: number
  keyword?: string
  status?: string
  has_orders?: boolean
}

export interface CustomerListResponse {
  success: boolean
  data: {
    customers: Customer[]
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
    customer: Customer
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

export interface MerchantRelationsResponse {
  success: boolean
  data: {
    merchant_relations: MerchantRelation[]
  }
}

// 客户优惠券
export interface CustomerCoupon {
  id: number
  user_coupon_no: string
  status: 'unused' | 'used' | 'expired' | 'locked'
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
  merchant: {
    id: number
    name: string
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

  getMerchantRelations(userNo: string) {
    return api.get<MerchantRelationsResponse>(`/customers/${userNo}/merchant_relations`)
  },

  getCoupons(userNo: string, params?: { page?: number; per_page?: number; status?: string; merchant_id?: number }) {
    return api.get<CustomerCouponsResponse>(`/customers/${userNo}/coupons`, { params })
  },

  toggleStatus(userNo: string) {
    return api.post<CustomerResponse>(`/customers/${userNo}/toggle_status`)
  }
}

export default customerApi
