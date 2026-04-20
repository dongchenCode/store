import { showToast } from 'vant'
import { isWechatMiniProgram, isWechatBrowser, miniProgramRedirectTo } from '@/utils/wechat'

/**
 * 联系客服
 * 仅支持小程序 webview 环境，跳转到小程序客服页面
 */
export function contactCustomerService(): void {
  const ua = window.navigator.userAgent
  const isMiniProgram = isWechatMiniProgram()
  const isWechat = isWechatBrowser()
  
  if (!isMiniProgram) {
    showToast('当前版本不支持客服功能')
    return
  }
  
  const path = window.APP_CONFIG?.customerServicePath
  miniProgramRedirectTo(path)
}
