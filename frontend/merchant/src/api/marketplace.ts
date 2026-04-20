import api from './index'
import type { Product } from './products'

export interface MarketplaceProduct extends Product {
  merchant?: {
    id: number
    name: string
    logo: string | null
    status: string
  }
}

export interface MarketplaceListParams {
  page?: number
  per_page?: number
  keyword?: string
  category_path?: string
  tag?: string
  min_price?: number
  max_price?: number
  merchant_id?: number
  sort?: 'newest' | 'price_asc' | 'price_desc' | 'sales'
  exclude_own?: boolean
}

export interface MarketplaceListResponse {
  success: boolean
  data: {
    products: MarketplaceProduct[]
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

export interface MarketplaceProductResponse {
  success: boolean
  data: MarketplaceProduct & {
    merchant?: {
      id: number
      name: string
      logo: string | null
      description: string | null
      status: string
    }
  }
}

export interface CopyProductResponse {
  success: boolean
  data: Product
  meta: {
    message: string
  }
}

// 获取商品市场列表
export const getMarketplaceList = (params: MarketplaceListParams = {}) => {
  return api.get<MarketplaceListResponse>('/marketplace', { params })
}

// 获取商品详情
export const getMarketplaceProduct = (id: string) => {
  return api.get<MarketplaceProductResponse>(`/marketplace/${id}`)
}

// 复制商品（卖同款）
export const copyProduct = (id: string) => {
  return api.post<CopyProductResponse>(`/marketplace/${id}/copy`)
}
