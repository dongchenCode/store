import api from './index'

// 分销规则
export interface DistributionRule {
  id: number
  target_type: 'Product' | 'Venue'
  target_id: string
  enabled: boolean
  commission_type: 'fixed' | 'percent'
  commission_value: number
  // 多级分销佣金
  level1_commission_type?: 'fixed' | 'percent'
  level1_commission_value?: number
  level2_commission_type?: 'fixed' | 'percent'
  level2_commission_value?: number
  start_at: string | null
  end_at: string | null
  in_period: boolean
  created_at: string
  updated_at: string
}

export interface DistributionRuleParams {
  target_type: 'Product' | 'Venue'
  target_id: string
  enabled?: boolean
  commission_type?: 'fixed' | 'percent'
  commission_value?: number
  // 多级分销佣金
  level1_commission_type?: 'fixed' | 'percent'
  level1_commission_value?: number
  level2_commission_type?: 'fixed' | 'percent'
  level2_commission_value?: number
  start_at?: string | null
  end_at?: string | null
}

// 分销链路节点
export interface PathNode {
  user_no: string
  name: string
  level: number
}

// 分销商
export interface Distributor {
  id: string
  user_no: string
  name: string
  email: string
  phone: string
  avatar: string | null
  activated_at: string
  level: number
  distributor_path: string | null
  path_info: PathNode[]
  total_commission_earned: number
  available_commission: number
  sub_distributors_count: number
  team_count: number
  orders_count: number
  invitation_code?: string
  parent_distributor?: {
    id?: string
    user_no: string
    name: string
  }
}

// 佣金记录
export interface CommissionRecord {
  id: number
  order_no: string
  order_amount: number
  level: number
  commission_type: 'fixed' | 'percent'
  commission_value: number
  commission_amount: number
  status: 'pending' | 'settled' | 'cancelled'
  rule_type: 'Product' | 'Venue'
  rule_id: string
  created_at: string
  settled_at: string | null
}

// 分销设置
export interface DistributionSettings {
  rule_priority: 'product' | 'venue'
  min_withdrawal_amount: number
  distributor_approval_required: boolean
  max_distributor_level?: number
  parent_share_ratio?: number
}

// 分销规则 API
export const distributionRulesApi = {
  // 获取规则列表
  list: (params?: { 
    page?: number
    per_page?: number
    target_type?: 'Product' | 'Venue'
    target_id?: string 
  }) => api.get('/distribution_rules', { params }),

  // 获取规则详情
  get: (id: number) => api.get(`/distribution_rules/${id}`),

  // 创建规则
  create: (data: DistributionRuleParams) => 
    api.post('/distribution_rules', { distribution_rule: data }),

  // 更新规则
  update: (id: number, data: Partial<DistributionRuleParams>) => 
    api.put(`/distribution_rules/${id}`, { distribution_rule: data }),

  // 删除规则
  delete: (id: number) => api.delete(`/distribution_rules/${id}`),

  // 启用/禁用规则
  toggle: (id: number) => api.post(`/distribution_rules/${id}/toggle`),

  // 获取分销设置
  getSettings: () => api.get('/distribution_rules/settings'),

  // 更新分销设置
  updateSettings: (data: Partial<DistributionSettings>) => 
    api.put('/distribution_rules/settings', { settings: data })
}

// 分销商 API
export const distributorsApi = {
  // 获取分销商列表
  list: (params?: { 
    page?: number
    per_page?: number
    keyword?: string 
  }) => api.get('/distributors', { params }),

  // 获取分销商详情
  get: (id: string) => api.get(`/distributors/${id}`),

  // 获取分销商佣金记录
  commissions: (id: string, params?: {
    page?: number
    per_page?: number
    status?: 'pending' | 'settled' | 'cancelled'
  }) => api.get(`/distributors/${id}/commissions`, { params }),

  // 获取直属下级分销商列表
  subDistributors: (id: string, params?: {
    page?: number
    per_page?: number
  }) => api.get(`/distributors/${id}/sub_distributors`, { params })
}

export default { distributionRulesApi, distributorsApi }
