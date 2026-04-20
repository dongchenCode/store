import api from './index'

// 优惠券类型
export type CouponType = 'amount_off' | 'percentage_off' | 'fixed_amount' | 'shipping_free'

// 使用范围类型
export type ScopeType = 'all_products' | 'category' | 'specific_products'

// 有效期类型
export type ValidityType = 'fixed_period' | 'relative_days'

// 用户优惠券状态
export type UserCouponStatus = 'unused' | 'used' | 'expired' | 'locked'

// 优惠券快照
export interface CouponSnapshot {
  name: string
  description: string | null
  coupon_type: CouponType
  discount_amount: number | null
  discount_rate: number | null
  min_amount: number | null
  max_discount: number | null
  scope_type: ScopeType
  scope_data: Record<string, any>
  stackable: boolean
}

// 可领取的优惠券
export interface Coupon {
  id: number
  name: string
  description: string | null
  coupon_type: CouponType
  discount_amount: number | null
  discount_rate: number | null
  min_amount: number | null
  max_discount: number | null
  scope_type: ScopeType
  scope_type_text: string
  validity_type: ValidityType
  valid_from: string | null
  valid_until: string | null
  valid_days: number | null
  per_user_limit: number | null
  remaining_quantity: number | null
  user_received_count: number
  can_receive: boolean
}

// 用户优惠券
export interface UserCoupon {
  id: number
  user_coupon_no: string
  status: UserCouponStatus
  valid_from: string
  valid_until: string
  used_at: string | null
  coupon_snapshot?: CouponSnapshot
  coupon?: {
    id: number
    name: string
    description: string | null
    coupon_type: CouponType
    discount_amount: number | null
    discount_rate: number | null
    min_amount: number | null
    merchant_id: number
  }
}

// 获取可领取的优惠券列表
export const getCoupons = (params?: { page?: number; per_page?: number }) => {
  return api.get<{ data: { coupons: Coupon[] }; meta: { pagination: any } }>('/coupons', { params })
}

// 获取优惠券详情
export const getCoupon = (id: number) => {
  return api.get<{ data: { coupon: Coupon } }>(`/coupons/${id}`)
}

// 领取优惠券
export const receiveCoupon = (id: number) => {
  return api.post<{ data: { user_coupon: UserCoupon }; message: string }>(`/coupons/${id}/receive`)
}

// 获取我的优惠券
export const getMyCoupons = (params?: { status?: UserCouponStatus; page?: number; per_page?: number }) => {
  return api.get<{ data: { user_coupons: UserCoupon[] }; meta: { pagination: any } }>('/my_coupons', { params })
}

// 获取可用优惠券（结算时）
export const getAvailableCoupons = (data: { product_amount: number; product_ids?: string[] }) => {
  return api.post<{ data: { user_coupons: UserCoupon[] } }>('/available_coupons', data)
}

// 格式化优惠券类型
export const formatCouponType = (type: CouponType): string => {
  const map: Record<CouponType, string> = {
    amount_off: '满减券',
    percentage_off: '折扣券',
    fixed_amount: '立减券',
    shipping_free: '运费券',
  }
  return map[type] || type
}

// 格式化使用范围
export const formatScopeType = (scopeType: ScopeType): string => {
  const map: Record<ScopeType, string> = {
    all_products: '全场通用',
    category: '指定品类',
    specific_products: '指定商品',
  }
  return map[scopeType] || scopeType
}

// 格式化优惠金额
export const formatDiscount = (coupon: Coupon | CouponSnapshot): string => {
  switch (coupon.coupon_type) {
    case 'amount_off':
    case 'fixed_amount':
    case 'shipping_free':
      return `¥${coupon.discount_amount}`
    case 'percentage_off':
      return `${coupon.discount_rate}折`
    default:
      return '-'
  }
}

// 格式化使用门槛
export const formatMinAmount = (coupon: Coupon | CouponSnapshot | { min_amount?: number | null }): string => {
  if (!coupon.min_amount || coupon.min_amount <= 0) {
    return '无门槛'
  }
  return `满${coupon.min_amount}元可用`
}

// 格式化状态
export const formatUserCouponStatus = (status: UserCouponStatus): { text: string; type: 'primary' | 'success' | 'warning' | 'danger' | 'default' } => {
  const map: Record<UserCouponStatus, { text: string; type: 'primary' | 'success' | 'warning' | 'danger' | 'default' }> = {
    unused: { text: '未使用', type: 'primary' },
    used: { text: '已使用', type: 'default' },
    expired: { text: '已过期', type: 'default' },
    locked: { text: '锁定中', type: 'warning' },
  }
  return map[status] || { text: status, type: 'default' }
}

// 计算优惠金额
export const calculateDiscount = (coupon: CouponSnapshot, orderAmount: number): number => {
  switch (coupon.coupon_type) {
    case 'amount_off':
    case 'fixed_amount':
      return coupon.discount_amount || 0
    case 'percentage_off':
      const discount = orderAmount * (1 - (coupon.discount_rate || 10) / 10)
      if (coupon.max_discount && coupon.max_discount > 0) {
        return Math.min(discount, coupon.max_discount)
      }
      return discount
    case 'shipping_free':
      return 0 // 运费券不在这里计算
    default:
      return 0
  }
}
