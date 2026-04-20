import api from './index'

export interface Category {
  id: string
  name: string
  path: string
  level: number
  products_count: number
}

export interface CategoryTreeNode extends Category {
  children: CategoryTreeNode[]
}

export interface CategoryListParams {
  level?: number
  keyword?: string
  tree?: boolean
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
    categories: CategoryTreeNode[]
  }
}

export const categoryApi = {
  list(params?: CategoryListParams) {
    return api.get<CategoryListResponse>('/categories', { params })
  },
  
  // 获取树形结构的分类列表
  tree() {
    return api.get<CategoryTreeResponse>('/categories', { params: { tree: true } })
  }
}

export default categoryApi
