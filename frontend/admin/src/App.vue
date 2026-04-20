<template>
  <router-view />

  <!-- 全局消息提示 -->
  <v-snackbar
    v-model="toastStore.current.show"
    :color="toastColor(toastStore.current.type)"
    location="top"
  >
    {{ toastStore.current.message }}
    <template #actions>
      <v-btn variant="text" size="small" @click="toastStore.hide()">
        关闭
      </v-btn>
    </template>
  </v-snackbar>
</template>

<script setup lang="ts">
import { useToastStore, type ToastType } from '@/stores/toast'

const toastStore = useToastStore()

const toastColor = (type: ToastType) => {
  const colors: Record<ToastType, string> = {
    success: 'success',
    error: 'error',
    warning: 'warning',
    info: 'info'
  }
  return colors[type]
}
</script>
