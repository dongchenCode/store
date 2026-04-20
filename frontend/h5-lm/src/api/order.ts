import api from './index'

export interface CreateOrderParams {
  address_id: string
  cart_item_ids: number[]
  user_coupon_id?: number
  remark?: string
}

export default {
  // 创建订单（从购物车）
  // 每个购物车商品已自带会场信息，下单时会重新校验会场有效性
  create(data: CreateOrderParams) {
    return api.post('/orders', data)
  },

  // 订单列表
  list(page = 1, status?: string) {
    return api.get('/orders', {
      params: { page, status, per_page: 10 }
    })
  },
  
  // 订单详情
  getDetail(orderNo: string) {
    return api.get(`/orders/${orderNo}`)
  },
  
  // 确认收货
  receive(orderNo: string) {
    return api.put(`/orders/${orderNo}/receive`)
  },
  
  // 取消订单
  cancel(orderNo: string) {
    return api.put(`/orders/${orderNo}/cancel`)
  },

  // 禄鸣支付
  pay(orderNo: string, password: string) {
    return api.post(`/orders/${orderNo}/pay`, { password })
  }
}
