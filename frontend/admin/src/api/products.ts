import api from './index'

// 规格选项
export interface SpecOption {
  name: string
  values: string[]
}

// 商品 SKU
export interface ProductSku {
  id: string
  specs: Record<string, string>
  price: number
  original_price?: number
  stock: number
  image?: string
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
  custom_field_values?: Record<string, string | number>
  merchant?: {
    id: number
    code: string
    name: string
    status?: string
    custom_fields?: Array<{
      name: string
      type: 'text' | 'number' | 'select'
      required: boolean
      options: string[]
    }>
  }
  category_hierarchy?: {
    id: string
    name: string
    path: string
    level: number
  }[]
  // 分销规则
  distribution_rule?: {
    id: number
    enabled: boolean
    commission_type: 'fixed' | 'percent'
    commission_value: number
    start_at?: string | null
    end_at?: string | null
  }
  // 物流规则
  shipping_rule?: {
    enabled?: boolean
    free_shipping_threshold?: number | null
    default_shipping_fee?: number | null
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
  merchant_id?: number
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

export const productApi = {
  list(params?: ProductListParams) {
    return api.get<ProductListResponse>('/products', { params })
  },

  get(id: string) {
    return api.get<ProductResponse>(`/products/${id}`)
  },

  ban(id: string) {
    return api.post<ProductResponse>(`/products/${id}/ban`)
  },

  unban(id: string) {
    return api.post<ProductResponse>(`/products/${id}/unban`)
  },

  approve(id: string) {
    return api.post<ProductResponse>(`/products/${id}/approve`)
  },

  reject(id: string, reason: string) {
    return api.post<ProductResponse>(`/products/${id}/reject`, { reject_reason: reason })
  },
}

export default productApi
