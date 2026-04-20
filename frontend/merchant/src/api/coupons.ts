import api from './index'

// 优惠券类型
export type CouponType = 'amount_off' | 'percentage_off' | 'fixed_amount' | 'shipping_free'

// 使用范围类型
export type ScopeType = 'all_products' | 'category' | 'specific_products'

// 有效期类型
export type ValidityType = 'fixed_period' | 'relative_days'

// 状态
export type CouponStatus = 'draft' | 'active' | 'paused' | 'finished'

// 使用场景
export type CouponScene = 'general' | 'new_user' | 'activity' | 'targeted'

// 使用范围数据
export interface ScopeData {
  category_paths?: string[]
  product_ids?: string[]
}

// 优惠券
export interface Coupon {
  id: number
  merchant_id: number
  name: string
  description: string | null
  coupon_no: string
  coupon_type: CouponType
  discount_amount: number | null
  discount_rate: number | null
  min_amount: number | null
  max_discount: number | null
  scope_type: ScopeType
  scope_data: ScopeData
  total_quantity: number | null
  received_quantity: number
  used_quantity: number
  per_user_limit: number | null
  validity_type: ValidityType
  valid_from: string | null
  valid_until: string | null
  valid_days: number | null
  status: CouponStatus
  scene: CouponScene
  stackable: boolean
  remaining_quantity: number | null
  created_at: string
  updated_at: string
}

// 创建/更新请求
export interface CouponRequest {
  name: string
  description?: string
  coupon_type: CouponType
  discount_amount?: number | null
  discount_rate?: number | null
  min_amount?: number | null
  max_discount?: number | null
  scope_type: ScopeType
  scope_data?: ScopeData
  total_quantity?: number | null
  per_user_limit?: number | null
  validity_type: ValidityType
  valid_from?: string | null
  valid_until?: string | null
  valid_days?: number | null
  scene?: CouponScene
  stackable?: boolean
}

// 优惠券类型选项
export const couponTypeOptions = [
  { value: 'amount_off', title: '满减券', description: '消费满一定金额后减免' },
  { value: 'percentage_off', title: '折扣券', description: '按比例折扣' },
  { value: 'fixed_amount', title: '立减券', description: '无门槛直接减免' },
  { value: 'shipping_free', title: '运费券', description: '减免运费' },
]

// 使用范围选项
export const scopeTypeOptions = [
  { value: 'all_products', title: '全场通用' },
  { value: 'category', title: '指定品类' },
  { value: 'specific_products', title: '指定商品' },
]

// 有效期类型选项
export const validityTypeOptions = [
  { value: 'fixed_period', title: '固定时间段' },
  { value: 'relative_days', title: '领取后N天' },
]

// 状态选项
export const statusOptions = [
  { value: 'draft', title: '草稿', color: 'grey' },
  { value: 'active', title: '进行中', color: 'success' },
  { value: 'paused', title: '已暂停', color: 'warning' },
  { value: 'finished', title: '已结束', color: 'error' },
]

// 场景选项
export const sceneOptions = [
  { value: 'general', title: '通用领取', color: 'primary', description: '活动页/商品页点击领取' },
  { value: 'new_user', title: '新用户注册', color: 'success', description: '新用户注册时自动赠送' },
  { value: 'activity', title: '活动赠送', color: 'warning', description: '促销活动、节日活动等' },
  { value: 'targeted', title: '定向发放', color: 'info', description: '针对沉睡用户/未支付订单用户' },
]

// 获取优惠券列表
export const getCoupons = (params?: { 
  page?: number
  per_page?: number
  status?: string
  coupon_type?: string
  scene?: string
}) => {
  return api.get<{ data: { coupons: Coupon[] }; meta: { pagination: any } }>('/coupons', { params })
}

// 获取优惠券详情
export const getCoupon = (id: number) => {
  return api.get<{ data: { coupon: Coupon } }>(`/coupons/${id}`)
}

// 创建优惠券
export const createCoupon = (data: CouponRequest) => {
  return api.post<{ data: { coupon: Coupon } }>('/coupons', { coupon: data })
}

// 更新优惠券
export const updateCoupon = (id: number, data: Partial<CouponRequest>) => {
  return api.patch<{ data: { coupon: Coupon } }>(`/coupons/${id}`, { coupon: data })
}

// 删除优惠券
export const deleteCoupon = (id: number) => {
  return api.delete(`/coupons/${id}`)
}

// 激活优惠券
export const activateCoupon = (id: number) => {
  return api.post(`/coupons/${id}/activate`)
}

// 暂停优惠券
export const pauseCoupon = (id: number) => {
  return api.post(`/coupons/${id}/pause`)
}

// 结束优惠券
export const finishCoupon = (id: number) => {
  return api.post(`/coupons/${id}/finish`)
}

// 发放结果
export interface DistributeResult {
  success_count: number
  failed_count: number
  success: { user_id: number; user_coupon_id: number }[]
  failed: { user_id: number; error: string }[]
}

// 定向发放优惠券
export const distributeCoupon = (id: number, userIds: number[], skipLimit = false) => {
  return api.post<{ success: boolean; message: string; data: DistributeResult }>(
    `/coupons/${id}/distribute`,
    { user_ids: userIds, skip_limit: skipLimit }
  )
}

// 格式化优惠券类型
export const formatCouponType = (type: CouponType): string => {
  const option = couponTypeOptions.find(o => o.value === type)
  return option?.title || type
}

// 格式化优惠金额
export const formatDiscount = (coupon: Coupon): string => {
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
export const formatMinAmount = (coupon: Coupon): string => {
  if (!coupon.min_amount || coupon.min_amount <= 0) {
    return '无门槛'
  }
  return `满¥${coupon.min_amount}可用`
}

// 格式化状态
export const formatStatus = (status: CouponStatus) => {
  const option = statusOptions.find(o => o.value === status)
  return option || { title: status, color: 'grey' }
}

// 格式化场景
export const formatScene = (scene: CouponScene | null) => {
  const option = sceneOptions.find(o => o.value === (scene || 'general'))
  return option || { title: '通用领取', color: 'primary' }
}
