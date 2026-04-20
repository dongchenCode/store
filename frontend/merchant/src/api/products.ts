import api from './index'

// 规格选项定义
export interface SpecOption {
  name: string
  values: string[]
}

// SKU定义
export interface ProductSku {
  id: string
  specs: Record<string, string>  // 如 { "颜色": "红色", "尺码": "S" }
  price: number
  original_price?: number | null
  stock: number
  image?: string | null
  is_default?: boolean  // 是否默认选中
  // 促销相关
  promotion_price?: number
  discount_rate?: number
  on_promotion?: boolean
  promotion_tag?: string
  promotion_start?: string
  promotion_end?: string
}

// 价格区间
export interface PriceRange {
  min: number
  max: number
}

export interface Product {
  id: string
  merchant_id: number
  name: string
  title: string
  description: string | null
  category_path: string | null
  price: number
  original_price: number | null
  status: string
  reject_reason?: string | null
  tags: string[]
  images: string[]
  stock: number
  sales_count: number
  sort_order: number
  created_at: string
  updated_at: string
  // 规格相关（商品必须有规格）
  spec_options: SpecOption[]
  skus: ProductSku[]
  price_range: PriceRange
  // 促销相关
  on_promotion?: boolean
  promotion_price_range?: PriceRange
  promotion_tag?: string
  min_effective_price?: number
  // 自定义字段值
  custom_field_values: Record<string, string | number>
  // 分销规则
  distribution_rule: {
    id: number
    enabled: boolean
    commission_type: 'fixed' | 'percent'
    commission_value: number
    start_at: string | null
    end_at: string | null
  } | null
  // 物流规则
  shipping_rule?: {
    enabled?: boolean
    free_shipping_threshold?: number | null
    default_shipping_fee?: number | null
    items_per_fee?: number | null
    restricted_provinces?: string[]
    non_free_shipping?: Record<string, number>
    remark?: string
  }
}

export interface ProductListParams {
  page?: number
  per_page?: number
  keyword?: string
  status?: string
  category_path?: string
  tag?: string
}

export interface ProductListResponse {
  success: boolean
  data: {
    products: Product[]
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

export interface ProductResponse {
  success: boolean
  data: {
    product: Product
  }
}

export interface CreateProductParams {
  name: string
  title: string
  description?: string
  category_path?: string
  sort_order?: number
  tags?: string[]
  images?: string[]
  // 规格相关（必填）
  spec_options: SpecOption[]
  skus: ProductSku[]
  // 自定义字段值
  custom_field_values?: Record<string, string | number>
  // 分销规则
  distribution_rule?: {
    enabled?: boolean
    commission_type?: 'fixed' | 'percent'
    commission_value?: number
    start_at?: string | null
    end_at?: string | null
  } | null
  // 物流规则
  shipping_rule?: {
    enabled?: boolean
    free_shipping_threshold?: number | null
    default_shipping_fee?: number | null
    items_per_fee?: number | null
    restricted_provinces?: string[]
    non_free_shipping?: Record<string, number>
    remark?: string
  }
}

export const productApi = {
  list(params?: ProductListParams) {
    return api.get<ProductListResponse>('/products', { params })
  },

  get(id: string) {
    return api.get<ProductResponse>(`/products/${id}`)
  },

  create(data: CreateProductParams) {
    return api.post<ProductResponse>('/products', { product: data })
  },

  update(id: string, data: Partial<CreateProductParams>) {
    return api.patch<ProductResponse>(`/products/${id}`, { product: data })
  },

  delete(id: string) {
    return api.delete(`/products/${id}`)
  },

  submitReview(id: string) {
    return api.post<ProductResponse>(`/products/${id}/submit_review`)
  },

  withdrawReview(id: string) {
    return api.post<ProductResponse>(`/products/${id}/withdraw_review`)
  },

  unpublish(id: string) {
    return api.post<ProductResponse>(`/products/${id}/unpublish`)
  },
}
