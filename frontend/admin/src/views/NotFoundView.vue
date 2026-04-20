<template>
  <v-container class="not-found-page fill-height">
    <v-row justify="center" align="center">
      <v-col cols="12" sm="8" md="6" lg="4" class="text-center">
        <div class="error-code">404</div>
        <h1 class="text-h5 font-weight-medium mb-2">页面不存在</h1>
        <p class="text-body-2 text-medium-emphasis mb-8">
          您访问的页面可能已被删除或暂时不可用
        </p>
        
        <div class="d-flex flex-column ga-3" style="max-width: 200px; margin: 0 auto;">
          <v-btn color="primary" block @click="goHome">
            返回首页
          </v-btn>
          <v-btn variant="outlined" block @click="goBack">
            返回上页
          </v-btn>
        </div>
      </v-col>
    </v-row>
  </v-container>
</template>

<script setup lang="ts">
import { useRouter } from 'vue-router'

const router = useRouter()

const goHome = () => {
  router.push({ name: 'dashboard' })
}

const goBack = () => {
  if (window.history.length > 1) {
    router.back()
  } else {
    router.push({ name: 'dashboard' })
  }
}
</script>

<style scoped>
.not-found-page {
  min-height: 100vh;
  background: #fff;
}

.error-code {
  font-size: 72px;
  font-weight: 600;
  color: #000;
  line-height: 1;
  margin-bottom: 16px;
}
</style>
