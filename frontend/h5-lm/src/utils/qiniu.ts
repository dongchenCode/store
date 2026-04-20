import * as qiniu from 'qiniu-js'
import upload from '@/api/upload'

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

// 最大文件大小 10MB
const MAX_FILE_SIZE = 10 * 1024 * 1024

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
      compressed: '?imageView2/2/w/1200/q/80',
      original: '',
    },
  }
}

/**
 * 生成带样式的图片URL
 */
export const getImageUrl = (key: string, style: 'thumbnail' | 'preview' | 'product' | 'compressed' | 'original' = 'product') => {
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
export const uploadFile = (
  file: File,
  token: string,
  key: string,
  onProgress?: (progress: UploadProgress) => void,
  imageStyle: 'thumbnail' | 'preview' | 'product' | 'compressed' | 'original' = 'product'
): Promise<UploadResult> & { unsubscribe: () => void } => {
  // 不指定 region，让 SDK 根据 token 自动判断区域
  const qiniuConfig = {
    useCdnDomain: true,
    forceDirect: true, // 小文件使用直传
  }

  const putExtra = {
    fname: file.name,
    mimeType: file.type,
  }

  let subscription: { unsubscribe: () => void } | null = null
  let resolvePromise: (result: UploadResult) => void
  let rejectPromise: (error: Error) => void

  const promise = new Promise<UploadResult>((resolve, reject) => {
    resolvePromise = resolve
    rejectPromise = reject

    const observable = qiniu.upload(file, key, token, putExtra, qiniuConfig)

    subscription = observable.subscribe({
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
        rejectPromise(new Error(err.message || '上传失败'))
      },
      complete(res: any) {
        resolvePromise({
          key: res.key,
          hash: res.hash,
          url: getImageUrl(res.key, imageStyle),
        })
      },
    })
  })

  // 添加取消方法到 promise
  ;(promise as Promise<UploadResult> & { unsubscribe: () => void }).unsubscribe = () => {
    subscription?.unsubscribe()
  }

  return promise as Promise<UploadResult> & { unsubscribe: () => void }
}

/**
 * 上传图片（简化接口）
 * @param file 要上传的文件
 * @param prefix 可选的前缀覆盖
 * @param onProgress 可选的进度回调
 */
export const uploadImage = async (
  file: File,
  prefix?: string,
  onProgress?: (progress: UploadProgress) => void
): Promise<UploadResult> => {
  // 验证文件大小
  if (!validateFileSize(file)) {
    throw new Error('文件大小不能超过10MB')
  }

  // 验证文件类型
  if (!validateFileType(file)) {
    throw new Error('不支持的文件格式，请上传 JPG、PNG、GIF 或 WebP 格式图片')
  }

  // 获取上传凭证
  const response = await upload.getToken(prefix)
  if (!response.data.success) {
    throw new Error('获取上传凭证失败')
  }

  const { token, prefix: serverPrefix } = response.data.data
  const finalPrefix = prefix || serverPrefix

  // 生成 key
  const key = generateKey(finalPrefix, file)

  // 上传文件
  return uploadFile(file, token, key, onProgress)
}

/**
 * 批量上传图片
 */
export const uploadImages = async (
  files: File[],
  options?: {
    prefix?: string
    imageStyle?: 'thumbnail' | 'preview' | 'product' | 'compressed' | 'original'
    onProgress?: (index: number, progress: UploadProgress) => void
    onComplete?: (index: number, result: UploadResult) => void
    onError?: (index: number, error: Error) => void
  }
): Promise<UploadResult[]> => {
  // 验证文件大小
  const invalidFiles = files.filter((file) => !validateFileSize(file))
  if (invalidFiles.length > 0) {
    throw new Error(`以下文件超过10MB限制: ${invalidFiles.map((f) => f.name).join(', ')}`)
  }

  // 验证文件类型
  const invalidTypes = files.filter((file) => !validateFileType(file))
  if (invalidTypes.length > 0) {
    throw new Error(`以下文件格式不支持: ${invalidTypes.map((f) => f.name).join(', ')}`)
  }

  // 获取上传凭证（只需要一个 token）
  const response = await upload.getToken(options?.prefix)
  if (!response.data.success) {
    throw new Error('获取上传凭证失败')
  }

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
        }, options?.imageStyle || 'product')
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
