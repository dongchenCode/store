import api from './index'

export default {
  // 获取首页数据（轮播图 + 商品列表）
  getHomeData(params?: { page?: number; category_path?: string }) {
    return api.get('/home', { params })
  }
}
