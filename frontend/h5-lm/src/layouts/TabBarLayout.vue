<template>
  <div class="tabbar-layout">
    <!-- <NavBar :showBack="isWeChatMiniProgram()"/> -->
    <div class="page-content">
      <router-view v-slot="{ Component }">
        <keep-alive>
          <component :is="Component" />
        </keep-alive>
      </router-view>
    </div>
    
    <van-tabbar v-model="active" fixed safe-area-inset-bottom @change="onTabChange">
      <van-tabbar-item name="home" icon="wap-home-o">首页</van-tabbar-item>
      <!-- <van-tabbar-item name="discover" icon="fire-o">发现</van-tabbar-item> -->
      <!-- <van-tabbar-item name="category" icon="apps-o">分类</van-tabbar-item> -->
      <van-tabbar-item name="cart" icon="cart-o" :badge="cartCount || ''">购物车</van-tabbar-item>
      <van-tabbar-item name="profile" icon="user-o">我的</van-tabbar-item>
    </van-tabbar>
  </div>
</template>

<script setup lang="ts">
import { ref, watch, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useCartStore } from '@/stores/cart'
import { useAuthStore } from '@/stores/auth'
import NavBar from '@/components/NavBar.vue'

const route = useRoute()
const router = useRouter()
const cartStore = useCartStore()
const authStore = useAuthStore()

const active = ref('home')

// 路由路径到 tab name 的映射
const pathToTab: Record<string, string> = {
  '/': 'home',
  '/discover': 'discover',
  '/category': 'category',
  '/cart': 'cart',
  '/profile': 'profile',
}

// tab name 到路由路径的映射
const tabToPath: Record<string, string> = {
  home: '/',
  discover: '/discover',
  category: '/category',
  cart: '/cart',
  profile: '/profile',
}

// 监听路由变化，同步 tabbar 状态
watch(
  () => route.path,
  (path) => {
    const tabName = pathToTab[path]
    if (tabName) {
      active.value = tabName
    }
  },
  { immediate: true }
)

// 监听登录状态，自动加载购物车
watch(
  () => authStore.isLoggedIn,
  (isLoggedIn) => {
    if (isLoggedIn && !cartStore.loaded) {
      cartStore.fetchCart()
    }
  },
  { immediate: true }
)

// 点击 tabbar 切换路由
const onTabChange = (name: string | number) => {
  const path = tabToPath[name as string]
  if (path && route.path !== path) {
    router.replace(path)
  }
}

const cartCount = computed(() => cartStore.totalCount)

/**
 * 判断当前 H5 页面是否在微信小程序 web-view 中打开
 * @returns {boolean} true 表示在小程序 web-view 中
 */
const isWeChatMiniProgram = (): boolean => {
  // 第一步：检查是否在微信环境中
  if (!/MicroMessenger/i.test(navigator.userAgent)) {
    return false;
  }
  // 第二步：检查 User-Agent 中是否包含小程序标识
  // 在微信小程序 web-view 中，UA 会包含 miniProgram 字样
  if (/miniProgram/i.test(navigator.userAgent)) {
    return true;
  }
  // 第三步：检查微信 JSSDK 是否存在
  if (window.wx && window.wx.miniProgram) {
    return true;
  }
  return false;
}

</script>

<style scoped>
.tabbar-layout {
  flex: 1;
  display: flex;
  flex-direction: column;
  height: 100%;
  overflow: hidden;
}

.page-content {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  /* 为底部 TabBar 预留空间（50px TabBar 高度 + 安全区域） */
  padding-bottom: calc(50px + constant(safe-area-inset-bottom));
  padding-bottom: calc(50px + env(safe-area-inset-bottom));
}
</style>
