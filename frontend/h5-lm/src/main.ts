import { createApp } from 'vue'
import { createPinia } from 'pinia'
import router from './router'
import App from './App.vue'

// 移动端适配（动态设置 html font-size）
import 'amfe-flexible'

// Vant 样式
import 'vant/lib/index.css'
// Vant 函数式组件样式（Toast, Dialog, Notify, ImagePreview）
import 'vant/es/toast/style'
import 'vant/es/dialog/style'
import 'vant/es/notify/style'
import 'vant/es/image-preview/style'
import 'vant/es/password-input/style'
import 'vant/es/number-keyboard/style'
// 全局样式
import './styles/main.scss'

// 触摸模拟器（开发环境在 PC 上使用）
import '@vant/touch-emulator'

// 全局禁用浏览器输入提示
const disableAutocomplete = () => {
  document.querySelectorAll('input:not([autocomplete])').forEach((input) => {
    input.setAttribute('autocomplete', 'off')
  })
}

// 使用 MutationObserver 监听 DOM 变化，自动处理新增的 input
const observer = new MutationObserver(disableAutocomplete)
observer.observe(document.body, { childList: true, subtree: true })

const app = createApp(App)

app.use(createPinia())
app.use(router)

app.mount('#app')
