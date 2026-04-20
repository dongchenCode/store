/// <reference types="vite/client" />

interface Window {
  APP_CONFIG: {
    apiBaseUrl: string
    appName: string
    appKey?: string
    qiniuDomain: string
    merchantCode?: string
    customerServicePath?: string
    miniProgramHomePath?: string
    yidun?: {
      captchaId: string
    }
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
  // 微信小程序 JS-SDK
  wx?: {
    miniProgram: {
      navigateBack: (options?: { delta?: number; success?: () => void; fail?: (err: any) => void }) => void
      navigateTo: (options: { url: string }) => void
      postMessage: (data: any) => void
      getEnv: (callback: (res: { miniprogram: boolean }) => void) => void
    }
  }
}

declare module '*.vue' {
  import type { DefineComponent } from 'vue'
  const component: DefineComponent<{}, {}, any>
  export default component
}

// 扩展 vant TagSize 类型，添加 small 和 mini
declare module 'vant/es' {
  export type TagSize = 'large' | 'medium' | 'small' | 'mini'
}
