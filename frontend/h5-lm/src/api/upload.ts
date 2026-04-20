import api from './index'

interface UploadTokenResponse {
  success: boolean
  data: {
    token: string
    prefix: string
    host: string
    region: string
  }
}

export default {
  // 获取上传 token
  getToken(prefix?: string) {
    return api.post<UploadTokenResponse>('/uploads/token', { prefix })
  }
}

// 重新导出 qiniu 工具函数供外部使用
export {
  uploadImage,
  uploadImages,
  uploadFile,
  getImageUrl,
  getRawImageUrl,
  getQiniuConfig,
  validateFileSize,
  validateFileType,
  type UploadResult,
  type UploadProgress
} from '@/utils/qiniu'
