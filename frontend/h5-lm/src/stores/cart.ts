import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import cartApi from '@/api/cart'

export interface CartItem {
  id: number
  productId: string
  skuId: string
  name: string
  title: string
  image: string
  price: number
  effectivePrice: number
  originalPrice?: number
  onPromotion?: boolean
  promotionPrice?: number
  promotionTag?: string
  skuName: string
  quantity: number
  stock: number
  venueNo?: string
  valid: boolean
  shippingRule?: {
    enabled?: boolean
    free_shipping_threshold?: number
    default_shipping_fee?: number
    items_per_fee?: number
    restricted_provinces?: string[]
    non_free_shipping?: Record<string, number>
    remark?: string
  }
}

export const useCartStore = defineStore('cart', () => {
  const items = ref<CartItem[]>([])
  const loading = ref(false)
  const loaded = ref(false)

  // 从 API 响应转换为 CartItem
  const mapApiItem = (item: any): CartItem => ({
    id: item.id,
    productId: item.product_id,
    skuId: item.sku_id,
    name: item.name || '',
    title: item.title || '',
    image: item.image || '',
    price: item.price || 0,
    effectivePrice: item.effective_price || item.price || 0,
    originalPrice: item.original_price,
    onPromotion: item.on_promotion,
    promotionPrice: item.promotion_price,
    promotionTag: item.promotion_tag,
    skuName: item.sku_name || '',
    quantity: item.quantity,
    stock: item.stock || 0,
    venueNo: item.venue_no,
    valid: item.valid !== false,
    shippingRule: item.shipping_rule
  })

  // 加载购物车
  const fetchCart = async () => {
    loading.value = true
    try {
      const { data } = await cartApi.getCart()
      if (data.success) {
        items.value = (data.data.items || []).map(mapApiItem)
        loaded.value = true
      }
    } catch (error) {
      console.error('Failed to fetch cart:', error)
    } finally {
      loading.value = false
    }
  }

  // 当前商户的购物车商品（后端已按商户过滤）
  const currentMerchantItems = computed(() => items.value)

  // 有效商品
  const validItems = computed(() => items.value.filter(item => item.valid))

  // 总数量
  const totalCount = computed(() => {
    return validItems.value.reduce((sum, item) => sum + item.quantity, 0)
  })

  // 总价
  const totalPrice = computed(() => {
    return validItems.value.reduce((sum, item) => sum + item.effectivePrice * item.quantity, 0)
  })

  // 添加商品
  const addItem = async (params: {
    productId: string
    skuId: string
    quantity: number
    venueNo?: string
  }) => {
    try {
      const { data } = await cartApi.addItem({
        product_id: params.productId,
        sku_id: params.skuId,
        quantity: params.quantity,
        venue_no: params.venueNo
      })
      if (data.success) {
        // 刷新购物车
        await fetchCart()
        return true
      }
      return false
    } catch (error) {
      console.error('Failed to add item:', error)
      return false
    }
  }

  // 更新数量
  const updateQuantity = async (id: number, quantity: number) => {
    const item = items.value.find(i => i.id === id)
    if (!item) return false

    const oldQuantity = item.quantity
    // 乐观更新
    item.quantity = Math.max(1, Math.min(quantity, item.stock))

    try {
      const { data } = await cartApi.updateItem(id, item.quantity)
      if (!data.success) {
        item.quantity = oldQuantity
        return false
      }
      return true
    } catch (error) {
      item.quantity = oldQuantity
      console.error('Failed to update quantity:', error)
      return false
    }
  }

  // 移除商品
  const removeItem = async (id: number) => {
    const index = items.value.findIndex(i => i.id === id)
    if (index === -1) return false

    const removed = items.value.splice(index, 1)[0]

    try {
      const { data } = await cartApi.removeItem(id)
      if (!data.success) {
        items.value.splice(index, 0, removed)
        return false
      }
      return true
    } catch (error) {
      items.value.splice(index, 0, removed)
      console.error('Failed to remove item:', error)
      return false
    }
  }

  // 批量删除
  const batchRemove = async (ids: number[]) => {
    try {
      const { data } = await cartApi.batchRemove(ids)
      if (data.success) {
        items.value = items.value.filter(item => !ids.includes(item.id))
        return true
      }
      return false
    } catch (error) {
      console.error('Failed to batch remove:', error)
      return false
    }
  }

  // 清空购物车
  const clear = async () => {
    try {
      const { data } = await cartApi.clear()
      if (data.success) {
        items.value = []
        return true
      }
      return false
    } catch (error) {
      console.error('Failed to clear cart:', error)
      return false
    }
  }

  // 重置状态（退出登录时调用）
  const reset = () => {
    items.value = []
    loaded.value = false
  }

  return {
    items,
    loading,
    loaded,
    currentMerchantItems,
    validItems,
    totalCount,
    totalPrice,
    fetchCart,
    addItem,
    updateQuantity,
    removeItem,
    batchRemove,
    clear,
    reset,
  }
})
