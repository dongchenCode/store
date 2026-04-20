import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    {
      path: '/login',
      name: 'login',
      component: () => import('@/views/LoginView.vue'),
      meta: { guest: true, title: '登录' },
    },
    {
      path: '/oauth/callback',
      name: 'oauth-callback',
      component: () => import('@/views/OAuthCallbackView.vue'),
      meta: { guest: true, title: 'OAuth 登录中...' },
    },
    {
      path: '/',
      component: () => import('@/layouts/DefaultLayout.vue'),
      meta: { requiresAuth: true },
      children: [
        {
          path: '',
          name: 'dashboard',
          component: () => import('@/views/DashboardView.vue'),
          meta: { title: '控制台' },
        },
        // 商户管理
        {
          path: 'merchants',
          name: 'merchants',
          component: () => import('@/views/merchants/MerchantListView.vue'),
          meta: { title: '商户管理' },
        },
        {
          path: 'merchants/:id',
          name: 'merchant-detail',
          component: () => import('@/views/merchants/MerchantDetailView.vue'),
          meta: { title: '商户详情' },
        },
        // 商户用户管理
        {
          path: 'merchant-users',
          name: 'merchant-users',
          component: () => import('@/views/merchant-users/MerchantUserListView.vue'),
          meta: { title: '商户用户' },
        },
        // 商品市场
        {
          path: 'products',
          name: 'products',
          component: () => import('@/views/products/ProductListView.vue'),
          meta: { title: '商品市场' },
        },
        {
          path: 'products/:id',
          name: 'product-detail',
          component: () => import('@/views/products/ProductDetailView.vue'),
          meta: { title: '商品详情' },
        },
        // 分类管理
        {
          path: 'categories',
          name: 'categories',
          component: () => import('@/views/categories/CategoryListView.vue'),
          meta: { title: '分类管理' },
        },
        // 订单管理
        {
          path: 'orders',
          name: 'orders',
          component: () => import('@/views/orders/OrderListView.vue'),
          meta: { title: '订单管理' },
        },
        {
          path: 'orders/:orderNo',
          name: 'order-detail',
          component: () => import('@/views/orders/OrderDetailView.vue'),
          meta: { title: '订单详情' },
        },
        // 售后工单
        {
          path: 'after-sale-tickets',
          name: 'after-sale-tickets',
          component: () => import('@/views/afterSale/TicketListView.vue'),
          meta: { title: '售后工单' },
        },
        {
          path: 'after-sale-tickets/:id',
          name: 'after-sale-ticket-detail',
          component: () => import('@/views/afterSale/TicketDetailView.vue'),
          meta: { title: '工单详情' },
        },
        // 客户池
        {
          path: 'customers',
          name: 'customers',
          component: () => import('@/views/customers/CustomerListView.vue'),
          meta: { title: '客户池' },
        },
        {
          path: 'customers/:userNo',
          name: 'customer-detail',
          component: () => import('@/views/customers/CustomerDetailView.vue'),
          meta: { title: '客户详情' },
        },
      ],
    },
    // 404 页面
    {
      path: '/:pathMatch(.*)*',
      name: 'not-found',
      component: () => import('@/views/NotFoundView.vue'),
      meta: { title: '页面未找到' },
    },
  ],
})

// 路由守卫
router.beforeEach((to, _from, next) => {
  const authStore = useAuthStore()

  // 设置页面标题
  const appTitle = (window as any).APP_CONFIG?.pageTitle
  if (to.meta.title) {
    document.title = `${to.meta.title} - ${appTitle}`
  } else {
    document.title = appTitle
  }

  if (to.meta.requiresAuth && !authStore.isAuthenticated) {
    next({ name: 'login' })
  } else if (to.meta.guest && authStore.isAuthenticated) {
    next({ name: 'dashboard' })
  } else {
    next()
  }
})

export default router
