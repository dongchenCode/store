<template>
  <v-app>
    <v-navigation-drawer v-model="drawer" permanent rail-expand-on-hover>
      <div class="pa-4">
        <div class="d-flex align-center">
          <v-icon size="28" color="primary" class="mr-2">mdi-shield-crown</v-icon>
          <div>
            <div class="text-h6 font-weight-bold">{{ appName }}</div>
            <div class="text-caption text-grey">Admin Portal</div>
          </div>
        </div>
      </div>

      <v-divider />

      <v-list density="compact" nav>
        <v-list-item
          prepend-icon="mdi-view-dashboard"
          :to="{ name: 'dashboard' }"
          exact
        >
          <v-list-item-title>控制台</v-list-item-title>
        </v-list-item>

        <v-list-subheader>商户管理</v-list-subheader>
        <v-list-item
          prepend-icon="mdi-store"
          :to="{ name: 'merchants' }"
        >
          <v-list-item-title>商户列表</v-list-item-title>
        </v-list-item>
        <v-list-item
          prepend-icon="mdi-account-group"
          :to="{ name: 'merchant-users' }"
        >
          <v-list-item-title>商户管理员</v-list-item-title>
        </v-list-item>

        <v-list-subheader>商品市场</v-list-subheader>
        <v-list-item
          prepend-icon="mdi-package-variant"
          :to="{ name: 'products' }"
        >
          <v-list-item-title>商品管理</v-list-item-title>
        </v-list-item>
        <v-list-item
          prepend-icon="mdi-tag-multiple"
          :to="{ name: 'categories' }"
        >
          <v-list-item-title>分类管理</v-list-item-title>
        </v-list-item>

        <v-list-subheader>订单管理</v-list-subheader>
        <v-list-item
          prepend-icon="mdi-clipboard-list"
          :to="{ name: 'orders' }"
        >
          <v-list-item-title>订单列表</v-list-item-title>
        </v-list-item>
        <v-list-item
          prepend-icon="mdi-headset"
          :to="{ name: 'after-sale-tickets' }"
        >
          <v-list-item-title>售后工单</v-list-item-title>
        </v-list-item>

        <v-list-subheader>客户管理</v-list-subheader>
        <v-list-item
          prepend-icon="mdi-account-multiple"
          :to="{ name: 'customers' }"
        >
          <v-list-item-title>客户池</v-list-item-title>
        </v-list-item>
      </v-list>
    </v-navigation-drawer>

    <v-app-bar flat density="compact">
      <v-btn icon @click="drawer = !drawer">
        <v-icon>mdi-menu</v-icon>
      </v-btn>

      <v-toolbar-title>{{ pageTitle }}</v-toolbar-title>

      <v-spacer />

      <v-menu>
        <template #activator="{ props }">
          <v-btn v-bind="props" variant="text">
            <v-avatar size="32" color="primary" class="mr-2">
              <span class="text-white text-caption">{{ userInitials }}</span>
            </v-avatar>
            {{ authStore.user?.name }}
            <v-icon end>mdi-chevron-down</v-icon>
          </v-btn>
        </template>
        <v-list density="compact">
          <v-list-item prepend-icon="mdi-logout" @click="handleLogout">
            <v-list-item-title>退出登录</v-list-item-title>
          </v-list-item>
        </v-list>
      </v-menu>
    </v-app-bar>

    <v-main>
      <router-view />
    </v-main>
  </v-app>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useEnumsStore } from '@/stores/enums'

const drawer = ref(true)
const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()
const enumsStore = useEnumsStore()

// 加载枚举数据
onMounted(() => {
  enumsStore.fetchEnums()
})

// 从配置中读取应用名称
const appName = computed(() => {
  return (window as any).APP_CONFIG?.appName || '管理平台'
})

const pageTitle = computed(() => {
  const titles: Record<string, string> = {
    dashboard: '控制台',
    merchants: '商户管理',
    'merchant-detail': '商户详情',
    'merchant-users': '商户用户',
    products: '商品市场',
    'product-detail': '商品预览',
    categories: '分类管理',
    orders: '订单管理',
    'order-detail': '订单详情',
    'after-sale-tickets': '售后工单',
    'after-sale-ticket-detail': '工单详情',
    customers: '客户池',
    'customer-detail': '客户详情',
  }
  return titles[route.name as string] || ''
})

const userInitials = computed(() => {
  const name = authStore.user?.name || ''
  return name.charAt(0).toUpperCase()
})

const handleLogout = async () => {
  await authStore.logout()
  router.push({ name: 'login' })
}
</script>
