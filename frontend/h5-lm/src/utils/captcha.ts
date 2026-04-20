/**
 * 网易易盾图形验证码封装
 * 文档: https://support.dun.163.com/documents/15588062143475712?docId=294963751458885632
 */

// 声明全局类型
declare global {
  interface Window {
    initNECaptchaWithFallback: (
      options: CaptchaOptions,
      onload: (instance: CaptchaInstance) => void,
      onerror: (error: Error) => void
    ) => void
  }
}

interface CaptchaOptions {
  element?: string | HTMLElement
  captchaId: string
  width?: string
  mode?: 'popup' | 'float' | 'embed'
  apiVersion?: number
  lang?: string
  popupStyles?: {
    position?: string
    top?: string
  }
  onVerify?: (err: Error | null, data: { validate: string } | null) => void
  onClose?: () => void
}

interface CaptchaInstance {
  verify: () => void
  refresh: () => void
  close: () => void
  destroy: () => void
}

/**
 * 初始化易盾验证码
 * @returns Promise<CaptchaInstance>
 */
export function initCaptcha(): Promise<CaptchaInstance> {
  return new Promise((resolve, reject) => {
    const captchaId = window.APP_CONFIG?.yidun?.captchaId
    if (!captchaId) {
      reject(new Error('未配置验证码 captchaId'))
      return
    }

    if (typeof window.initNECaptchaWithFallback !== 'function') {
      reject(new Error('验证码脚本未加载'))
      return
    }

    window.initNECaptchaWithFallback(
      {
        captchaId,
        mode: 'popup',
        apiVersion: 2,
        width: '320px',
        lang: 'zh-CN',
        popupStyles: {
          position: 'fixed',
          top: '30%'
        }
      },
      (instance) => {
        resolve(instance)
      },
      (error) => {
        reject(error)
      }
    )
  })
}

/**
 * 执行验证码验证
 * @param instance 验证码实例
 * @returns Promise<string> 验证成功返回 validate 值
 */
export function verifyCaptcha(instance: CaptchaInstance): Promise<string> {
  return new Promise((resolve, reject) => {
    const captchaId = window.APP_CONFIG?.yidun?.captchaId
    if (!captchaId) {
      reject(new Error('未配置验证码 captchaId'))
      return
    }

    // 重新初始化以设置 onVerify 回调
    window.initNECaptchaWithFallback(
      {
        captchaId,
        mode: 'popup',
        apiVersion: 2,
        width: '320px',
        lang: 'zh-CN',
        popupStyles: {
          position: 'fixed',
          top: '30%'
        },
        onVerify: (err, data) => {
          if (err) {
            // 验证失败，内部会自动 refresh
            return
          }
          if (data?.validate) {
            resolve(data.validate)
          }
        }
      },
      (newInstance) => {
        newInstance.verify()
      },
      (error) => {
        reject(error)
      }
    )
  })
}

/**
 * 一键式验证：初始化并弹出验证码
 * @returns Promise<string> 验证成功返回 validate 值
 */
export function showCaptcha(): Promise<string> {
  return new Promise((resolve, reject) => {
    const captchaId = window.APP_CONFIG?.yidun?.captchaId
    if (!captchaId) {
      reject(new Error('未配置验证码 captchaId'))
      return
    }

    if (typeof window.initNECaptchaWithFallback !== 'function') {
      reject(new Error('验证码脚本未加载'))
      return
    }

    window.initNECaptchaWithFallback(
      {
        captchaId,
        mode: 'popup',
        apiVersion: 2,
        width: '320px',
        lang: 'zh-CN',
        popupStyles: {
          position: 'fixed',
          top: '30%'
        },
        onVerify: (err, data) => {
          if (err) {
            // 验证失败，内部会自动 refresh
            return
          }
          if (data?.validate) {
            resolve(data.validate)
          }
        },
        onClose: () => {
          // 用户关闭验证码弹窗，reject 以便调用方能够重置状态
          reject(new Error('用户取消验证'))
        }
      },
      (instance) => {
        instance.verify()
      },
      (error) => {
        reject(error)
      }
    )
  })
}
