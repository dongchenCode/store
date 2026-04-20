import { defineStore } from 'pinia'
import { ref } from 'vue'

export type ToastType = 'success' | 'error' | 'warning' | 'info'

export interface Toast {
  message: string
  type: ToastType
  show: boolean
}

export const useToastStore = defineStore('toast', () => {
  const current = ref<Toast>({
    message: '',
    type: 'info',
    show: false
  })

  const show = (message: string, type: ToastType = 'info', timeout = 3000) => {
    current.value = {
      message,
      type,
      show: true
    }
    
    if (timeout > 0) {
      setTimeout(() => {
        hide()
      }, timeout)
    }
  }

  const success = (message: string, timeout = 3000) => show(message, 'success', timeout)
  const error = (message: string, timeout = 5000) => show(message, 'error', timeout)
  const warning = (message: string, timeout = 4000) => show(message, 'warning', timeout)
  const info = (message: string, timeout = 3000) => show(message, 'info', timeout)

  const hide = () => {
    current.value.show = false
  }

  return {
    current,
    show,
    success,
    error,
    warning,
    info,
    hide
  }
})
