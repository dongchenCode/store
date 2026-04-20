import api from './index'

export default {
  // 搜索商品
  search(keyword: string, page = 1, perPage = 20) {
    return api.get('/products', {
      params: { keyword, page, per_page: perPage }
    })
  },
  
  // 获取商品详情
  getDetail(id: string) {
    return api.get(`/products/${id}`)
  }
}
