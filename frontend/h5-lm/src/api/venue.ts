import api from './index'

export default {
  // 会场列表
  list() {
    return api.get('/venues')
  },

  // 会场详情
  getDetail(id: string) {
    return api.get(`/venues/${id}`)
  },

  // 会场商品列表
  getProducts(id: string, page = 1) {
    return api.get(`/venues/${id}/products`, {
      params: { page, per_page: 20 }
    })
  }
}
