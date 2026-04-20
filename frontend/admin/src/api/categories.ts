import api from './index'

export interface Category {
  id: string
  name: string
  path: string
  level: number
  sort_order: number
  status: string
  icon: string | null
  description: string | null
  products_count: number
  created_at: string
  updated_at: string
}

export interface CategoryNode {
  id: string
  name: string
  path: string
  level: number
  products_count: number
  children: CategoryNode[]
}

export interface CategoryListParams {
  level?: number
  active_only?: boolean
  parent_path?: string
  keyword?: string
}

export interface CategoryListResponse {
  success: boolean
  data: {
    categories: Category[]
  }
}

export interface CategoryTreeResponse {
  success: boolean
  data: {
    categories: CategoryNode[]
  }
}

export interface CategoryResponse {
  success: boolean
  data: {
    category: Category
  }
}

export interface CreateCategoryParams {
  name: string
  path: string
  sort_order?: number
  status?: string
  icon?: string
  description?: string
}

export const categoryApi = {
  list(params?: CategoryListParams) {
    return api.get<CategoryListResponse>('/categories', { params })
  },

  tree() {
    return api.get<CategoryTreeResponse>('/categories/tree')
  },

  get(id: string) {
    return api.get<CategoryResponse>(`/categories/${id}`)
  },

  create(data: CreateCategoryParams) {
    return api.post<CategoryResponse>('/categories', { category: data })
  },

  update(id: string, data: Partial<CreateCategoryParams>) {
    return api.patch<CategoryResponse>(`/categories/${id}`, { category: data })
  },

  delete(id: string) {
    return api.delete(`/categories/${id}`)
  },
}
