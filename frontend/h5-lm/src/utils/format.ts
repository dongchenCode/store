/**
 * 格式化价格，分离整数和小数部分
 */
export const formatPrice = (price: number): { integer: string; decimal: string } => {
  const fixed = price.toFixed(2)
  const [integer, decimal] = fixed.split('.')
  return { integer, decimal }
}

/**
 * 格式化价格为字符串
 */
export const formatPriceString = (price: number): string => {
  return `¥${price.toFixed(2)}`
}

/**
 * 获取商品显示价格（支持价格区间和促销价格）
 */
export const getProductDisplayPrice = (product: { 
  price?: number
  price_range?: { min: number; max: number }
  min_effective_price?: number
  on_promotion?: boolean
}): number => {
  // 如果有有效价格（考虑促销），优先使用
  if (product.min_effective_price !== undefined) {
    return product.min_effective_price
  }
  return product.price_range?.min ?? product.price ?? 0
}

/**
 * 获取商品原价（用于划线展示）
 */
export const getProductOriginalPrice = (product: {
  price?: number
  original_price?: number
  on_promotion?: boolean
}): number | undefined => {
  // 如果在促销中，显示原价（即正常售价）
  if (product.on_promotion) {
    return product.price
  }
  // 否则显示 original_price
  return product.original_price
}
