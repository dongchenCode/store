import { uploadApi } from '@/api/upload'

// 动态导入 qiniu-js 避免模块加载问题
let qiniuModule: typeof import('qiniu-js') | null = null
const getQiniu = async () => {
  if (!qiniuModule) {
    qiniuModule = await import('qiniu-js')
  }
  return qiniuModule
}

// qiniu-js 上传进度类型
interface QiniuUploadProgress {
  total: {
    loaded: number
    total: number
    percent: number
  }
}

export interface UploadResult {
  key: string
  hash: string
  url: string
}

export interface UploadProgress {
  loaded: number
  total: number
  percent: number
}

export interface UploadTask {
  file: File
  key: string
  progress: number
  status: 'pending' | 'uploading' | 'success' | 'error'
  result?: UploadResult
  error?: string
  subscription?: { unsubscribe: () => void }
}

// 最大文件大小 2MB
const MAX_FILE_SIZE = 2 * 1024 * 1024

/**
 * 获取七牛配置
 */
export const getQiniuConfig = () => {
  return window.APP_CONFIG?.qiniu || {
    host: '',
    imageStyle: {
      thumbnail: '?imageView2/2/w/200/h/200/q/80',
      preview: '?imageView2/2/w/400/h/400/q/85',
      product: '?imageView2/2/w/800/h/800/q/90',
      original: '',
    },
  }
}

/**
 * 生成带样式的图片URL
 */
export const getImageUrl = (key: string, style: 'thumbnail' | 'preview' | 'product' | 'original' = 'product') => {
  const config = getQiniuConfig()
  const baseUrl = `${config.host}/${key}`
  const styleParam = config.imageStyle?.[style] || ''
  return `${baseUrl}${styleParam}`
}

/**
 * 获取原始图片URL（不带处理参数）
 */
export const getRawImageUrl = (key: string) => {
  const config = getQiniuConfig()
  return `${config.host}/${key}`
}

/**
 * 验证文件大小
 */
export const validateFileSize = (file: File, maxSize: number = MAX_FILE_SIZE): boolean => {
  return file.size <= maxSize
}

/**
 * 验证文件类型
 */
export const validateFileType = (file: File, acceptTypes: string[] = ['image/jpeg', 'image/png', 'image/gif', 'image/webp']): boolean => {
  return acceptTypes.includes(file.type)
}

/**
 * 生成文件 key
 */
const generateKey = (prefix: string, file: File): string => {
  const ext = file.name.split('.').pop()?.toLowerCase() || 'jpg'
  const date = new Date().toISOString().slice(0, 10).replace(/-/g, '')
  const uuid = crypto.randomUUID()
  return `${prefix}/${date}/${uuid}.${ext}`
}

/**
 * 使用 qiniu-js SDK 上传单个文件
 */
export const uploadFile = async (
  file: File,
  token: string,
  key: string,
  onProgress?: (progress: UploadProgress) => void
): Promise<UploadResult> => {
  const qiniu = await getQiniu()

  // 不指定 region，让 SDK 根据 token 自动判断区域
  const qiniuConfig = {
    useCdnDomain: true,
    forceDirect: true, // 小文件使用直传
  }

  const putExtra = {
    fname: file.name,
    mimeType: file.type,
  }

  return new Promise<UploadResult>((resolve, reject) => {
    const observable = qiniu.upload(file, key, token, putExtra, qiniuConfig)

    observable.subscribe({
      next(res: any) {
        if (onProgress) {
          onProgress({
            loaded: res.total.loaded,
            total: res.total.total,
            percent: Math.round(res.total.percent),
          })
        }
      },
      error(err: any) {
        reject(new Error(err.message || '上传失败'))
      },
      complete(res: any) {
        resolve({
          key: res.key,
          hash: res.hash,
          url: getImageUrl(res.key, 'product'),
        })
      },
    })
  })
}

/**
 * 批量上传文件（使用同一个 token）
 */
export const uploadFiles = async (
  files: File[],
  options?: {
    prefix?: string
    onProgress?: (index: number, progress: UploadProgress) => void
    onComplete?: (index: number, result: UploadResult) => void
    onError?: (index: number, error: Error) => void
  }
): Promise<UploadResult[]> => {
  // 验证文件大小
  const invalidFiles = files.filter((file) => !validateFileSize(file))
  if (invalidFiles.length > 0) {
    throw new Error(`以下文件超过2MB限制: ${invalidFiles.map((f) => f.name).join(', ')}`)
  }

  // 验证文件类型
  const invalidTypes = files.filter((file) => !validateFileType(file))
  if (invalidTypes.length > 0) {
    throw new Error(`以下文件格式不支持: ${invalidTypes.map((f) => f.name).join(', ')}`)
  }

  // 获取上传凭证（只需要一个 token）
  const response = await uploadApi.getToken()
  const { token, prefix: serverPrefix } = response.data.data
  const prefix = options?.prefix || serverPrefix

  const results: UploadResult[] = []

  // 并行上传所有文件
  await Promise.all(
    files.map(async (file, index) => {
      const key = generateKey(prefix, file)

      try {
        const result = await uploadFile(file, token, key, (progress) => {
          options?.onProgress?.(index, progress)
        })
        results[index] = result
        options?.onComplete?.(index, result)
      } catch (error) {
        options?.onError?.(index, error as Error)
        throw error
      }
    })
  )

  return results
}

export default {
  getQiniuConfig,
  getImageUrl,
  getRawImageUrl,
  validateFileSize,
  validateFileType,
  uploadFile,
  uploadFiles,
}
