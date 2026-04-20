import api from './index'

export interface Venue {
  id: string  // venue_no (BSON ObjectId)
  name: string
  title: string
  description: string | null
  tags: string[]
  section: string
  section_name: string
  status: 'inactive' | 'active'
  sort_order: number
  cover_images: string[]
  products_count: number
  created_at: string
  updated_at: string

  // 折扣信息
  discount_type: 'amount_off' | 'percent_off' | null
  discount_type_name: string | null
  discount_threshold: number | null
  discount_value: number | null
  discount_enabled: boolean
  discount_start_at: string | null
  discount_end_at: string | null
  discount_active: boolean
  discount_description: string | null

  // 分销规则
  distribution_rule_priority: 'product' | 'venue' | null
  distribution_rule: {
    id: number
    enabled: boolean
    commission_type: 'fixed' | 'percent'
    commission_value: number
    start_at: string | null
    end_at: string | null
  } | null
}

export interface VenueProduct {
  id: string
  name: string
  title: string
  price: number
  stock: number
  status: string
  images: string[]
}

export interface Section {
  value: string
  label: string
}

export interface VenueListResponse {
  success: boolean
  message: string
  data: {
    venues: Venue[]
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

export interface VenueResponse {
  success: boolean
  message: string
  data: {
    venue: Venue
  }
}

export interface SectionsResponse {
  success: boolean
  message: string
  data: {
    sections: Section[]
  }
}

export interface VenueProductsResponse {
  success: boolean
  message: string
  data: {
    products: VenueProduct[]
  }
}

export interface VenueParams {
  name: string
  title: string
  description?: string
  tags?: string[]
  section: string
  status?: 'inactive' | 'active'
  sort_order?: number
  cover_images?: string[]

  // 折扣相关
  discount_type?: 'amount_off' | 'percent_off' | null
  discount_threshold?: number | null
  discount_value?: number | null
  discount_enabled?: boolean
  discount_start_at?: string | null
  discount_end_at?: string | null

  // 分销规则
  distribution_rule_priority?: 'product' | 'venue' | null
  distribution_rule?: {
    enabled?: boolean
    level1_commission_type?: 'fixed' | 'percent'
    level1_commission_value?: number
    level2_commission_type?: 'fixed' | 'percent'
    level2_commission_value?: number
    start_at?: string | null
    end_at?: string | null
  } | null
}

const venuesApi = {
  // 获取会场列表
  list(params?: {
    page?: number
    per_page?: number
    section?: string
    status?: string
    q?: string
  }) {
    return api.get<VenueListResponse>('/venues', { params })
  },

  // 获取会场详情
  get(id: string) {
    return api.get<VenueResponse>(`/venues/${id}`)
  },

  // 创建会场
  create(data: VenueParams) {
    return api.post<VenueResponse>('/venues', { venue: data })
  },

  // 更新会场
  update(id: string, data: Partial<VenueParams>) {
    return api.patch<VenueResponse>(`/venues/${id}`, { venue: data })
  },

  // 删除会场
  delete(id: string) {
    return api.delete(`/venues/${id}`)
  },

  // 获取板块选项
  getSections() {
    return api.get<SectionsResponse>('/venues/sections')
  },

  // 获取会场商品
  getProducts(id: string) {
    return api.get<VenueProductsResponse>(`/venues/${id}/products`)
  },

  // 添加商品到会场
  addProducts(id: string, productIds: string[]) {
    return api.post(`/venues/${id}/add_products`, { product_ids: productIds })
  },

  // 移除商品
  removeProduct(id: string, productId: string) {
    return api.delete(`/venues/${id}/remove_product`, { data: { product_id: productId } })
  },

  // 重新排序商品
  reorderProducts(id: string, productIds: string[]) {
    return api.post(`/venues/${id}/reorder_products`, { product_ids: productIds })
  }
}

export default venuesApi
