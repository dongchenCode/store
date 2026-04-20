import * as qiniu from 'qiniu-js'
import { uploadApi } from '@/api/upload'

// 从 window.APP_CONFIG 获取七牛配置
declare global {
  interface Window {
    APP_CONFIG: {
      qiniu?: {
        host: string
        imageStyle?: {
          thumbnail?: string
          preview?: string
          product?: string
          original?: string
        }
      }
    }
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
export const uploadFile = (
  file: File,
  token: string,
  key: string,
  onProgress?: (progress: UploadProgress) => void
): Promise<UploadResult> & { unsubscribe: () => void } => {
  const config = getQiniuConfig()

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
          url: getImageUrl(res.key, 'product'),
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

/**
 * 压缩图片后上传
 */
export const compressAndUpload = async (
  file: File,
  token: string,
  key: string,
  options?: {
    quality?: number
    maxWidth?: number
    maxHeight?: number
    noCompressIfLarger?: boolean
    onProgress?: (progress: UploadProgress) => void
  }
): Promise<UploadResult> => {
  // 使用七牛 SDK 的图片压缩功能
  const compressOptions = {
    quality: options?.quality ?? 0.92,
    maxWidth: options?.maxWidth ?? 1920,
    maxHeight: options?.maxHeight ?? 1920,
    noCompressIfLarger: options?.noCompressIfLarger ?? true,
  }

  const compressResult = await qiniu.compressImage(file, compressOptions)
  const compressedFile = compressResult.dist as File

  return uploadFile(compressedFile, token, key, options?.onProgress)
}

/**
 * 创建图片上传器（带状态管理）
 */
export const createImageUploader = () => {
  const tasks: UploadTask[] = []
  let token: string | null = null
  let prefix: string = ''

  return {
    /**
     * 初始化（获取上传凭证）
     */
    async init() {
      const response = await uploadApi.getToken()
      token = response.data.data.token
      prefix = response.data.data.prefix
      return { token, prefix }
    },

    /**
     * 添加文件到任务队列
     */
    addFiles(files: File[]): UploadTask[] {
      const newTasks = files.map((file) => ({
        file,
        key: generateKey(prefix, file),
        progress: 0,
        status: 'pending' as const,
      }))
      tasks.push(...newTasks)
      return newTasks
    },

    /**
     * 开始上传所有待上传的任务
     */
    async uploadAll(
      onTaskUpdate?: (task: UploadTask, index: number) => void
    ): Promise<UploadResult[]> {
      if (!token) {
        await this.init()
      }

      const pendingTasks = tasks.filter((t) => t.status === 'pending')

      await Promise.all(
        pendingTasks.map(async (task) => {
          const index = tasks.indexOf(task)
          task.status = 'uploading'
          onTaskUpdate?.(task, index)

          try {
            const uploadPromise = uploadFile(task.file, token!, task.key, (progress) => {
              task.progress = progress.percent
              onTaskUpdate?.(task, index)
            })

            task.subscription = { unsubscribe: uploadPromise.unsubscribe }
            task.result = await uploadPromise
            task.status = 'success'
            task.progress = 100
          } catch (error) {
            task.status = 'error'
            task.error = (error as Error).message
          }

          onTaskUpdate?.(task, index)
        })
      )

      return tasks.filter((t) => t.result).map((t) => t.result!)
    },

    /**
     * 取消指定任务
     */
    cancelTask(index: number) {
      const task = tasks[index]
      if (task?.subscription) {
        task.subscription.unsubscribe()
        task.status = 'error'
        task.error = '已取消'
      }
    },

    /**
     * 移除任务
     */
    removeTask(index: number) {
      this.cancelTask(index)
      tasks.splice(index, 1)
    },

    /**
     * 清空所有任务
     */
    clear() {
      tasks.forEach((task) => task.subscription?.unsubscribe())
      tasks.length = 0
      token = null
    },

    /**
     * 获取所有任务
     */
    getTasks() {
      return tasks
    },

    /**
     * 选择文件并上传
     */
    async selectAndUpload(options?: {
      multiple?: boolean
      maxCount?: number
      onProgress?: (index: number, progress: UploadProgress) => void
      onComplete?: (index: number, result: UploadResult) => void
      onError?: (index: number, error: Error) => void
    }): Promise<UploadResult[]> {
      return new Promise((resolve, reject) => {
        const input = document.createElement('input')
        input.type = 'file'
        input.accept = 'image/jpeg,image/png,image/gif,image/webp'
        input.multiple = options?.multiple ?? true

        input.onchange = async (e) => {
          const target = e.target as HTMLInputElement
          let files = Array.from(target.files || [])

          if (files.length === 0) {
            resolve([])
            return
          }

          // 限制数量
          if (options?.maxCount && files.length > options.maxCount) {
            files = files.slice(0, options.maxCount)
          }

          try {
            const results = await uploadFiles(files, {
              onProgress: options?.onProgress,
              onComplete: options?.onComplete,
              onError: options?.onError,
            })
            resolve(results)
          } catch (error) {
            reject(error)
          }
        }

        input.click()
      })
    },
  }
}

export default {
  getQiniuConfig,
  getImageUrl,
  getRawImageUrl,
  validateFileSize,
  validateFileType,
  uploadFile,
  uploadFiles,
  compressAndUpload,
  createImageUploader,
}
