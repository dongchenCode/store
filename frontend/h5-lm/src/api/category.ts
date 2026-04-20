import api from './index'

export default {
  // 获取分类树
  getCategories() {
    return api.get('/categories')
  },
  
  // 获取分类下的商品
  getProducts(categoryId: string, page = 1, perPage = 20) {
    return api.get(`/categories/${categoryId}/products`, {
      params: { page, per_page: perPage }
    })
  }
}
