import api from './index'

export interface EnumOption {
  text: string
  value: string
}

export interface EnumsResponse {
  success: boolean
  message: string
  data: {
    order_statuses: EnumOption[]
    order_shipping_types: EnumOption[]
    after_sale_ticket_request_types: EnumOption[]
    after_sale_ticket_statuses: EnumOption[]
    after_sale_ticket_resolution_types: EnumOption[]
    payment_transaction_types: EnumOption[]
    payment_transaction_statuses: EnumOption[]
    payment_methods: EnumOption[]
    coupon_types: EnumOption[]
    coupon_statuses: EnumOption[]
    coupon_scope_types: EnumOption[]
    user_coupon_statuses: EnumOption[]
    merchant_statuses: EnumOption[]
    product_statuses: EnumOption[]
  }
}

export function getEnums() {
  return api.get<EnumsResponse>('/enums')
}

export default {
  getEnums
}
