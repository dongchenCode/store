import wx from 'weixin-js-sdk'
import api from '@/api'

// 微信 SDK 配置状态
let isConfigured = false
let configPromise: Promise<void> | null = null

/**
 * 初始化微信 JS SDK
 * @param jsApiList 需要使用的 JS 接口列表
 */
export async function initWechatSdk(jsApiList: string[] = []): Promise<void> {
  // 非微信环境直接返回
  if (!isWechatBrowser()) {
    console.log('[Wechat] 非微信环境，跳过 SDK 初始化')
    return
  }

  // 已配置成功，直接返回
  if (isConfigured) {
    return
  }

  // 正在配置中，等待配置完成
  if (configPromise) {
    return configPromise
  }

  configPromise = doConfig(jsApiList)
  return configPromise
}

/**
 * 执行微信 SDK 配置
 */
async function doConfig(jsApiList: string[]): Promise<void> {
  try {
    // 获取当前页面 URL（不含 hash）
    const url = window.location.href.split('#')[0]

    // 调用后端获取签名配置
    const response = await api.get('/wechat/js_config', { params: { url } })
    
    if (!response.data.success) {
      throw new Error(response.data.message || '获取微信配置失败')
    }

    const config = response.data.data

    // 配置微信 SDK
    wx.config({
      debug: import.meta.env.DEV, // 开发环境开启调试
      appId: config.app_id,
      timestamp: Number(config.timestamp),
      nonceStr: config.nonce_str,
      signature: config.signature,
      jsApiList: (jsApiList.length > 0 ? jsApiList : [
        'updateAppMessageShareData',
        'updateTimelineShareData',
        'chooseWXPay',
        'scanQRCode',
        'getLocation',
        'openLocation',
      ]) as any,
    })

    // 等待配置结果
    await new Promise<void>((resolve, reject) => {
      wx.ready(() => {
        console.log('[Wechat] SDK 配置成功')
        isConfigured = true
        resolve()
      })

      wx.error((res: any) => {
        console.error('[Wechat] SDK 配置失败:', res)
        reject(new Error(res.errMsg || '微信 SDK 配置失败'))
      })
    })
  } catch (error) {
    console.error('[Wechat] SDK 初始化失败:', error)
    configPromise = null
    throw error
  }
}

/**
 * 判断是否在微信浏览器中
 */
export function isWechatBrowser(): boolean {
  const ua = window.navigator.userAgent.toLowerCase()
  return ua.includes('micromessenger')
}

/**
 * 判断是否在微信小程序 webview 中
 */
export function isWechatMiniProgram(): boolean {
  const ua = window.navigator.userAgent.toLowerCase()
  return ua.includes('miniprogram') || (window as any).__wxjs_environment === 'miniprogram'
}

/**
 * 微信支付
 */
export function wechatPay(payParams: {
  timestamp: string | number
  nonceStr: string
  package: string
  signType: string
  paySign: string
}): Promise<void> {
  return new Promise((resolve, reject) => {
    wx.chooseWXPay({
      timestamp: Number(payParams.timestamp),
      nonceStr: payParams.nonceStr,
      package: payParams.package,
      signType: payParams.signType as 'MD5' | 'HMAC-SHA256' | 'RSA',
      paySign: payParams.paySign,
      success: () => {
        resolve()
      },
      fail: (res: any) => {
        reject(new Error(res.errMsg || '支付失败'))
      },
      cancel: () => {
        reject(new Error('用户取消支付'))
      },
    })
  })
}

/**
 * 设置分享内容
 */
export function setShareData(options: {
  title: string
  desc: string
  link: string
  imgUrl: string
}): void {
  if (!isConfigured) {
    console.warn('[Wechat] SDK 未配置，无法设置分享')
    return
  }

  // 分享给朋友
  wx.updateAppMessageShareData({
    title: options.title,
    desc: options.desc,
    link: options.link,
    imgUrl: options.imgUrl,
    success: () => {},
  })

  // 分享到朋友圈
  wx.updateTimelineShareData({
    title: options.title,
    link: options.link,
    imgUrl: options.imgUrl,
    success: () => {},
  })
}

/**
 * 扫一扫
 */
export function scanQRCode(needResult = true): Promise<string> {
  return new Promise((resolve, reject) => {
    wx.scanQRCode({
      needResult: needResult ? 1 : 0,
      scanType: ['qrCode', 'barCode'],
      success: (res: any) => {
        resolve(res.resultStr)
      },
      fail: (res: any) => {
        reject(new Error(res.errMsg || '扫码失败'))
      },
    })
  })
}

// ==================== 小程序 Webview 专用 API ====================
// 以下 API 不需要 wx.config() 初始化，可直接在小程序 webview 中使用

/**
 * 获取小程序环境信息
 */
export function getMiniProgramEnv(): Promise<{ miniprogram: boolean }> {
  return new Promise((resolve) => {
    wx.miniProgram.getEnv((res) => {
      resolve(res)
    })
  })
}

/**
 * 跳转到小程序页面（保留当前页面）
 * @param url 小程序页面路径，如 '/pages/goods/index?id=123'
 */
export function miniProgramNavigateTo(url: string): void {
  wx.miniProgram.navigateTo({ url })
}

/**
 * 跳转到小程序页面（关闭当前页面）
 * @param url 小程序页面路径
 */
export function miniProgramRedirectTo(url: string): void {
  wx.miniProgram.redirectTo({ url })
}

/**
 * 跳转到小程序 tabBar 页面
 * @param url 小程序 tabBar 页面路径
 */
export function miniProgramSwitchTab(url: string): void {
  wx.miniProgram.switchTab({ url })
}

/**
 * 关闭所有页面，打开小程序某个页面
 * @param url 小程序页面路径
 */
export function miniProgramReLaunch(url: string): void {
  wx.miniProgram.reLaunch({ url })
}

/**
 * 返回小程序上一页面
 * @param delta 返回的页面数，默认 1
 */
export function miniProgramNavigateBack(delta = 1): void {
  (wx.miniProgram.navigateBack as any)({ delta })
}

/**
 * 向小程序发送消息
 * 消息会在小程序 web-view 的 bindmessage 事件中接收
 * 注意：只有在特定时机（后退、组件销毁、分享）才会触发
 * @param data 要发送的数据
 */
export function miniProgramPostMessage(data: Record<string, any>): void {
  wx.miniProgram.postMessage({ data })
}

export default {
  initWechatSdk,
  isWechatBrowser,
  isWechatMiniProgram,
  wechatPay,
  setShareData,
  scanQRCode,
  // 小程序 webview 专用
  getMiniProgramEnv,
  miniProgramNavigateTo,
  miniProgramRedirectTo,
  miniProgramSwitchTab,
  miniProgramReLaunch,
  miniProgramNavigateBack,
  miniProgramPostMessage,
}
