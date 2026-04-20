<template>
  <v-app>
    <v-navigation-drawer v-model="drawer" permanent>
      <!-- 顶部固定区域 -->
      <template #prepend>
        <div class="pa-4">
          <div class="d-flex align-center mb-4">
            <v-icon size="28" class="mr-2">mdi-store</v-icon>
            <div>
              <div class="text-h6 font-weight-bold">{{ appName }}</div>
              <div class="text-caption text-grey">Merchant Portal</div>
            </div>
          </div>

          <!-- 商户选择器 -->
          <v-select
            v-if="authStore.merchants.length > 1"
            v-model="selectedMerchant"
            :items="authStore.merchants"
            item-title="name"
            item-value="id"
            label="当前商户"
            return-object
            density="compact"
            variant="outlined"
            autocomplete="off"
            @update:model-value="onMerchantChange"
          />
        </div>
        <v-divider />
      </template>

      <!-- 中间可滚动区域 -->
      <v-list nav density="compact">
        <v-list-item
          prepend-icon="mdi-view-dashboard"
          :to="{ name: 'dashboard' }"
          exact
        >
          <v-list-item-title>控制台</v-list-item-title>
        </v-list-item>

        <v-list-subheader>商品</v-list-subheader>
        <v-list-item prepend-icon="mdi-package-variant" :to="{ name: 'products' }">
          <v-list-item-title>我的商品</v-list-item-title>
        </v-list-item>
        <v-list-item prepend-icon="mdi-form-textbox" :to="{ name: 'product-fields' }">
          <v-list-item-title>扩展信息</v-list-item-title>
        </v-list-item>

        <v-list-subheader>营销</v-list-subheader>
        <v-list-item prepend-icon="mdi-image-multiple" :to="{ name: 'banners' }">
          <v-list-item-title>轮播图</v-list-item-title>
        </v-list-item>
        <v-list-item prepend-icon="mdi-view-grid" :to="{ name: 'venues' }">
          <v-list-item-title>会场管理</v-list-item-title>
        </v-list-item>
        <v-list-item prepend-icon="mdi-ticket-percent" :to="{ name: 'coupons' }">
          <v-list-item-title>优惠券</v-list-item-title>
        </v-list-item>
        
        <v-list-subheader>分销</v-list-subheader>
        <v-list-item prepend-icon="mdi-account-group" :to="{ name: 'distributors' }">
          <v-list-item-title>分销商</v-list-item-title>
        </v-list-item>

        <v-list-subheader>订单</v-list-subheader>
        <v-list-item prepend-icon="mdi-clipboard-list" :to="{ name: 'orders' }">
          <v-list-item-title>订单管理</v-list-item-title>
        </v-list-item>
        <v-list-item prepend-icon="mdi-headset" :to="{ name: 'after-sale-tickets' }">
          <v-list-item-title>售后工单</v-list-item-title>
        </v-list-item>

        <v-list-subheader>客户</v-list-subheader>
        <v-list-item prepend-icon="mdi-account-multiple" :to="{ name: 'customers' }">
          <v-list-item-title>客户池</v-list-item-title>
        </v-list-item>

        <v-list-subheader>采购</v-list-subheader>
        <v-list-item prepend-icon="mdi-store-search" :to="{ name: 'marketplace' }">
          <v-list-item-title>商品市场</v-list-item-title>
        </v-list-item>

        <v-list-subheader>设置</v-list-subheader>
        <v-list-item prepend-icon="mdi-headphones" :to="{ name: 'customer-service' }">
          <v-list-item-title>客服配置</v-list-item-title>
        </v-list-item>
      </v-list>

      <!-- 底部固定区域 -->
      <template #append>
        <div class="pa-4">
          <v-divider class="mb-4" />
          <div class="d-flex align-center mb-3">
            <v-avatar size="32" color="grey-lighten-3">
              <v-icon size="20">mdi-account</v-icon>
            </v-avatar>
            <div class="ml-3">
              <div class="text-body-2 font-weight-medium">{{ authStore.user?.name }}</div>
              <div class="text-caption text-grey">{{ authStore.user?.email }}</div>
            </div>
          </div>
          <v-btn block variant="outlined" color="grey" size="small" @click="handleLogout">
            <v-icon start size="16">mdi-logout</v-icon>
            退出登录
          </v-btn>
        </div>
      </template>
    </v-navigation-drawer>

    <v-main>
      <router-view />
    </v-main>
  </v-app>
</template>

<script setup lang="ts">
import { ref, watch, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useEnumsStore } from '@/stores/enums'
import type { Merchant } from '@/api/auth'

const router = useRouter()
const authStore = useAuthStore()
const enumsStore = useEnumsStore()
const drawer = ref(true)

// 加载枚举数据
onMounted(() => {
  enumsStore.fetchEnums()
})

// 从配置中读取应用名称
const appName = computed(() => {
  return (window as any).APP_CONFIG?.appName || '商户中心'
})

const selectedMerchant = ref<Merchant | null>(authStore.currentMerchant)

watch(() => authStore.currentMerchant, (val) => {
  selectedMerchant.value = val
})

const onMerchantChange = (merchant: Merchant) => {
  authStore.switchMerchant(merchant)
  // 切换商户后刷新当前页面数据
  router.go(0)
}

const handleLogout = async () => {
  await authStore.logout()
  router.push({ name: 'login' })
}
</script>
