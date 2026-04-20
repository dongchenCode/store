import api from './index'

export default {
  // 地址列表
  list() {
    return api.get('/addresses')
  },

  // 地址详情
  getDetail(id: string) {
    return api.get(`/addresses/${id}`)
  },

  // 创建地址
  create(data: any) {
    return api.post('/addresses', data)
  },

  // 更新地址
  update(id: string, data: any) {
    return api.put(`/addresses/${id}`, data)
  },

  // 删除地址
  delete(id: string) {
    return api.delete(`/addresses/${id}`)
  },

  // 设为默认
  setDefault(id: string) {
    return api.put(`/addresses/${id}/set_default`)
  },
}
