import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { getEnums, type EnumOption } from '@/api/enums'

export const useEnumsStore = defineStore('enums', () => {
  const loaded = ref(false)
  const loading = ref(false)

  // 枚举数据
  const orderStatuses = ref<EnumOption[]>([])
  const orderShippingTypes = ref<EnumOption[]>([])
  const afterSaleTicketRequestTypes = ref<EnumOption[]>([])
  const afterSaleTicketStatuses = ref<EnumOption[]>([])
  const afterSaleTicketResolutionTypes = ref<EnumOption[]>([])
  const paymentTransactionTypes = ref<EnumOption[]>([])
  const paymentTransactionStatuses = ref<EnumOption[]>([])
  const paymentMethods = ref<EnumOption[]>([])
  const couponTypes = ref<EnumOption[]>([])
  const couponStatuses = ref<EnumOption[]>([])
  const couponScopeTypes = ref<EnumOption[]>([])
  const userCouponStatuses = ref<EnumOption[]>([])
  const merchantStatuses = ref<EnumOption[]>([])
  const productStatuses = ref<EnumOption[]>([])

  // 转换为 Vuetify v-select 格式 { title, value }
  const toVuetifyOptions = (options: EnumOption[]) => {
    return options.map(opt => ({ title: opt.text, value: opt.value }))
  }

  // Vuetify 格式的选项（用于 v-select）
  const orderStatusOptions = computed(() => toVuetifyOptions(orderStatuses.value))
  const orderShippingTypeOptions = computed(() => toVuetifyOptions(orderShippingTypes.value))
  const ticketRequestTypeOptions = computed(() => toVuetifyOptions(afterSaleTicketRequestTypes.value))
  const ticketStatusOptions = computed(() => toVuetifyOptions(afterSaleTicketStatuses.value))
  const ticketResolutionTypeOptions = computed(() => toVuetifyOptions(afterSaleTicketResolutionTypes.value))
  const transactionTypeOptions = computed(() => toVuetifyOptions(paymentTransactionTypes.value))
  const transactionStatusOptions = computed(() => toVuetifyOptions(paymentTransactionStatuses.value))
  const paymentMethodOptions = computed(() => toVuetifyOptions(paymentMethods.value))
  const couponTypeOptions = computed(() => toVuetifyOptions(couponTypes.value))
  const couponStatusOptions = computed(() => toVuetifyOptions(couponStatuses.value))
  const couponScopeTypeOptions = computed(() => toVuetifyOptions(couponScopeTypes.value))
  const userCouponStatusOptions = computed(() => toVuetifyOptions(userCouponStatuses.value))
  const merchantStatusOptions = computed(() => toVuetifyOptions(merchantStatuses.value))
  const productStatusOptions = computed(() => toVuetifyOptions(productStatuses.value))

  // 辅助函数：获取枚举文本
  const getEnumText = (options: EnumOption[], value: string): string => {
    return options.find(opt => opt.value === value)?.text || value
  }

  // 售后工单状态颜色映射
  const ticketStatusColorMap: Record<string, string> = {
    pending: 'warning',
    processing: 'info',
    pending_return: 'warning',
    returned: 'info',
    exchanged: 'success',
    refunded: 'success',
    closed: 'default',
    cancelled: 'default',
    rejected: 'error'
  }

  // 获取售后工单状态文本
  const getTicketStatusText = (status: string) => getEnumText(afterSaleTicketStatuses.value, status)
  // 获取售后工单状态颜色
  const getTicketStatusColor = (status: string) => ticketStatusColorMap[status] || 'default'
  // 获取售后工单诉求类型文本
  const getTicketRequestTypeText = (type: string) => getEnumText(afterSaleTicketRequestTypes.value, type)
  // 获取订单状态文本
  const getOrderStatusText = (status: string) => getEnumText(orderStatuses.value, status)

  // 加载枚举数据
  async function fetchEnums() {
    if (loaded.value || loading.value) return

    loading.value = true
    try {
      const { data } = await getEnums()
      if (data.success) {
        orderStatuses.value = data.data.order_statuses
        orderShippingTypes.value = data.data.order_shipping_types
        afterSaleTicketRequestTypes.value = data.data.after_sale_ticket_request_types
        afterSaleTicketStatuses.value = data.data.after_sale_ticket_statuses
        afterSaleTicketResolutionTypes.value = data.data.after_sale_ticket_resolution_types
        paymentTransactionTypes.value = data.data.payment_transaction_types
        paymentTransactionStatuses.value = data.data.payment_transaction_statuses
        paymentMethods.value = data.data.payment_methods
        couponTypes.value = data.data.coupon_types
        couponStatuses.value = data.data.coupon_statuses
        couponScopeTypes.value = data.data.coupon_scope_types
        userCouponStatuses.value = data.data.user_coupon_statuses
        merchantStatuses.value = data.data.merchant_statuses
        productStatuses.value = data.data.product_statuses
        loaded.value = true
      }
    } catch (error) {
      console.error('Failed to fetch enums:', error)
    } finally {
      loading.value = false
    }
  }

  // 重置
  function $reset() {
    loaded.value = false
    orderStatuses.value = []
    orderShippingTypes.value = []
    afterSaleTicketRequestTypes.value = []
    afterSaleTicketStatuses.value = []
    afterSaleTicketResolutionTypes.value = []
    paymentTransactionTypes.value = []
    paymentTransactionStatuses.value = []
    paymentMethods.value = []
    couponTypes.value = []
    couponStatuses.value = []
    couponScopeTypes.value = []
    userCouponStatuses.value = []
    merchantStatuses.value = []
    productStatuses.value = []
  }

  return {
    loaded,
    loading,
    // 原始数据
    orderStatuses,
    orderShippingTypes,
    afterSaleTicketRequestTypes,
    afterSaleTicketStatuses,
    afterSaleTicketResolutionTypes,
    paymentTransactionTypes,
    paymentTransactionStatuses,
    paymentMethods,
    couponTypes,
    couponStatuses,
    couponScopeTypes,
    userCouponStatuses,
    merchantStatuses,
    productStatuses,
    // Vuetify 格式
    orderStatusOptions,
    orderShippingTypeOptions,
    ticketRequestTypeOptions,
    ticketStatusOptions,
    ticketResolutionTypeOptions,
    transactionTypeOptions,
    transactionStatusOptions,
    paymentMethodOptions,
    couponTypeOptions,
    couponStatusOptions,
    couponScopeTypeOptions,
    userCouponStatusOptions,
    merchantStatusOptions,
    productStatusOptions,
    // 辅助函数
    getTicketStatusText,
    getTicketStatusColor,
    getTicketRequestTypeText,
    getOrderStatusText,
    // 方法
    fetchEnums,
    $reset
  }
})
