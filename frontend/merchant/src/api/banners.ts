import api from './index'

export interface Banner {
  id: number
  title: string
  image_url: string
  link_url: string | null
  platform: 'all' | 'miniprogram' | 'h5' | 'app'
  platform_name: string
  status: 'inactive' | 'active'
  status_name: string
  sort_order: number
  start_at: string | null
  end_at: string | null
  created_at: string
  updated_at: string
}

export interface BannerListResponse {
  success: boolean
  message: string
  data: {
    banners: Banner[]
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

export interface BannerResponse {
  success: boolean
  message: string
  data: {
    banner: Banner
  }
}

export interface BannerFormData {
  title: string
  image_url: string
  link_url?: string
  platform: string
  status: string
  sort_order: number
  start_at?: string | null
  end_at?: string | null
}

export interface BannerListParams {
  page?: number
  per_page?: number
  status?: string
  platform?: string
}

// 获取轮播图列表
export const getBanners = (params?: BannerListParams) => {
  return api.get<BannerListResponse>('/banners', { params })
}

// 获取单个轮播图
export const getBanner = (id: number) => {
  return api.get<BannerResponse>(`/banners/${id}`)
}

// 创建轮播图
export const createBanner = (data: BannerFormData) => {
  return api.post<BannerResponse>('/banners', { banner: data })
}

// 更新轮播图
export const updateBanner = (id: number, data: Partial<BannerFormData>) => {
  return api.patch<BannerResponse>(`/banners/${id}`, { banner: data })
}

// 删除轮播图
export const deleteBanner = (id: number) => {
  return api.delete<{ success: boolean; message: string }>(`/banners/${id}`)
}

// 更新轮播图状态
export const updateBannerStatus = (id: number, status: 'active' | 'inactive') => {
  return api.patch<BannerResponse>(`/banners/${id}`, { banner: { status } })
}
