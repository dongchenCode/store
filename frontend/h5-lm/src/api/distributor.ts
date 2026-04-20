import api from './index'

// 分销商信息
export interface DistributorInfo {
  id: string
  name: string
  email: string
  phone: string
  avatar: string | null
  is_distributor: boolean
  invitation_code: string
  distributor_activated_at: string
  total_commission_earned: number
  available_commission: number
  pending_commission: number
  sub_distributors_count: number
  team_count: number
  total_orders_count: number
  distributor_level: number
  max_level: number
  can_invite: boolean
  parent_distributor: {
    id: string
    name: string
  } | null
}

// 下级分销商
export interface SubDistributor {
  id: string
  name: string
  avatar: string | null
  activated_at: string
  total_commission: number
}

// 下级分销商树形节点
export interface SubDistributorTreeNode {
  id: string
  name: string
  avatar: string | null
  level: number
  team_count: number
  total_commission: number
  activated_at: string
}

// 佣金记录
export interface CommissionRecord {
  id: number
  order_no: string
  level: 1 | 2
  commission_amount: number
  item_amount: number
  status: 'pending' | 'settled' | 'cancelled'
  status_text?: string
  created_at: string
  settled_at: string | null
}

// 邀请信息
export interface InvitationInfo {
  distributor: {
    id: string
    name: string
    avatar: string | null
    level: number
  }
  invitation_code: string
  can_invite: boolean
  max_level: number
}

export const distributorApi = {
  // 查看邀请信息
  getInvitation: (code: string) => 
    api.get(`/distributors/invitation/${code}`),

  // 申请成为分销商
  apply: (invitationCode?: string) => 
    api.post('/distributors/apply', { 
      invitation_code: invitationCode 
    }),

  // 获取分销商信息
  getInfo: () => 
    api.get('/distributors/info'),

  // 获取直属下级分销商列表
  getSubDistributors: () =>
    api.get('/distributors/sub_distributors'),

  // 获取佣金记录
  getCommissions: (params?: { page?: number; per_page?: number; status?: string }) =>
    api.get('/distributors/commissions', { params })
}

export default distributorApi
