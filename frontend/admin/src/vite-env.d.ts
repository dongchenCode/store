/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_API_BASE_URL: string
  readonly VITE_QINIU_DOMAIN: string
  readonly VITE_APP_NAME: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}

interface Window {
  APP_CONFIG: {
    apiBaseUrl: string
    appName: string
    qiniuDomain: string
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

declare module '*.vue' {
  import type { DefineComponent } from 'vue'
  const component: DefineComponent<{}, {}, any>
  export default component
}
