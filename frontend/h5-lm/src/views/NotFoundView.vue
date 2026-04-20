<template>
  <div class="not-found-page">
    <div class="not-found-content">
      <div class="error-code">404</div>
      <div class="error-title">页面不存在</div>
      <div class="error-desc">您访问的页面可能已被删除或暂时不可用</div>
      
      <div class="actions">
        <van-button type="primary" block @click="goHome">
          返回首页
        </van-button>
        <van-button plain block @click="goBack">
          返回上页
        </van-button>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { useRouter } from 'vue-router'

const router = useRouter()

const goHome = () => {
  router.push({ name: 'home' })
}

const goBack = () => {
  if (window.history.length > 1) {
    router.back()
  } else {
    router.push({ name: 'home' })
  }
}
</script>

<style scoped lang="scss">
.not-found-page {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  background: #fff;
  padding: 24px;
}

.not-found-content {
  text-align: center;
  width: 100%;
  max-width: 280px;
}

.error-code {
  font-size: 64px;
  font-weight: 600;
  color: #000;
  line-height: 1;
  margin-bottom: 16px;
}

.error-title {
  font-size: 18px;
  font-weight: 500;
  color: #000;
  margin-bottom: 8px;
}

.error-desc {
  font-size: 14px;
  color: #666;
  line-height: 1.5;
  margin-bottom: 32px;
}

.actions {
  display: flex;
  flex-direction: column;
  gap: 12px;
}
</style>
