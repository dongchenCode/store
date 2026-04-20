import api from './index'

export interface ExpressCompany {
  id: number
  name: string
  code: string
  company_type: string
}

export interface ExpressCompanyListParams {
  keyword?: string
  company_type?: string
  page?: number
  per_page?: number
}

export interface ExpressCompanyListResponse {
  success: boolean
  data: {
    express_companies: ExpressCompany[]
  }
  meta?: {
    pagination: {
      current_page: number
      per_page: number
      total_pages: number
      total_count: number
    }
  }
}

export interface DetectResponse {
  success: boolean
  data: {
    companies: ExpressCompany[]
  }
}

export const expressCompaniesApi = {
  // 获取快递公司列表
  list(params?: ExpressCompanyListParams) {
    return api.get<ExpressCompanyListResponse>('/express_companies', { params })
  },

  // 根据运单号自动识别快递公司
  detect(trackingNo: string) {
    return api.post<DetectResponse>('/express_companies/detect', { tracking_no: trackingNo })
  }
}

export default expressCompaniesApi
