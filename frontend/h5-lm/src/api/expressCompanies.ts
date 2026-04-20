import api from './index'

export interface ExpressCompany {
  id: number
  name: string
  code: string
  company_type: string
}

export default {
  // 根据快递单号智能识别快递公司
  detect(trackingNo: string) {
    return api.post<{ success: boolean; data: { companies: ExpressCompany[] }; message?: string }>('/express_companies/detect', { tracking_no: trackingNo })
  }
}
