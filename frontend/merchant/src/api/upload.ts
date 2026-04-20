import api from './index'

export interface UploadTokenResponse {
  token: string
  prefix: string
  host: string
  region: string
}

export const uploadApi = {
  // 获取上传凭证（一个 token 可用于批量上传）
  getToken() {
    return api.post<{ success: boolean; data: UploadTokenResponse }>('/uploads/token')
  },
}
