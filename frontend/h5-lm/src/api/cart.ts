import api from './index'

export interface CartItemParams {
  product_id: string
  sku_id: string
  quantity: number
  venue_no?: string
  source?: 'cart' | 'buy_now'
}

export default {
  // 获取购物车
  getCart() {
    return api.get('/cart')
  },

  // 添加商品到购物车
  addItem(params: CartItemParams) {
    return api.post('/cart/items', { cart_item: params })
  },

  // 更新购物车商品数量
  updateItem(id: number, quantity: number) {
    return api.patch(`/cart/items/${id}`, { quantity })
  },

  // 删除购物车商品
  removeItem(id: number) {
    return api.delete(`/cart/items/${id}`)
  },

  // 批量删除购物车商品
  batchRemove(ids: number[]) {
    return api.post('/cart/batch_destroy', { ids })
  },

  // 清空购物车
  clear() {
    return api.delete('/cart')
  }
}
