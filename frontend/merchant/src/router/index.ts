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
        // 商品管理（二级路由）
        {
          path: 'products',
          name: 'products',
          component: () => import('@/views/products/ProductListView.vue'),
          meta: { title: '商品管理' },
        },
        {
          path: 'products/new',
          name: 'product-new',
          component: () => import('@/views/products/ProductFormView.vue'),
          meta: { title: '新增商品' },
        },
        {
          path: 'products/:id/edit',
          name: 'product-edit',
          component: () => import('@/views/products/ProductFormView.vue'),
          meta: { title: '编辑商品' },
        },
        {
          path: 'products/:id',
          name: 'product-detail',
          component: () => import('@/views/products/ProductDetailView.vue'),
          meta: { title: '商品详情' },
        },
        // 自定义字段管理
        {
          path: 'product-fields',
          name: 'product-fields',
          component: () => import('@/views/products/CustomFieldsView.vue'),
          meta: { title: '自定义字段' },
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
        // 商品市场
        {
          path: 'marketplace',
          name: 'marketplace',
          component: () => import('@/views/marketplace/MarketplaceView.vue'),
          meta: { title: '商品市场' },
        },
        // 轮播图管理
        {
          path: 'banners',
          name: 'banners',
          component: () => import('@/views/banners/BannerListView.vue'),
          meta: { title: '轮播图管理' },
        },
        {
          path: 'banners/new',
          name: 'banner-new',
          component: () => import('@/views/banners/BannerFormView.vue'),
          meta: { title: '新增轮播图' },
        },
        {
          path: 'banners/:id/edit',
          name: 'banner-edit',
          component: () => import('@/views/banners/BannerFormView.vue'),
          meta: { title: '编辑轮播图' },
        },
        // 会场管理
        {
          path: 'venues',
          name: 'venues',
          component: () => import('@/views/venues/VenueListView.vue'),
          meta: { title: '会场管理' },
        },
        {
          path: 'venues/new',
          name: 'venue-new',
          component: () => import('@/views/venues/VenueFormView.vue'),
          meta: { title: '新增会场' },
        },
        {
          path: 'venues/:id/edit',
          name: 'venue-edit',
          component: () => import('@/views/venues/VenueFormView.vue'),
          meta: { title: '编辑会场' },
        },
        {
          path: 'venues/:id/products',
          name: 'venue-products',
          component: () => import('@/views/venues/VenueProductsView.vue'),
          meta: { title: '会场商品' },
        },
        // 优惠券管理
        {
          path: 'coupons',
          name: 'coupons',
          component: () => import('@/views/coupons/CouponListView.vue'),
          meta: { title: '优惠券管理' },
        },
        {
          path: 'coupons/new',
          name: 'coupon-new',
          component: () => import('@/views/coupons/CouponFormView.vue'),
          meta: { title: '新增优惠券' },
        },
        {
          path: 'coupons/:id/edit',
          name: 'coupon-edit',
          component: () => import('@/views/coupons/CouponFormView.vue'),
          meta: { title: '编辑优惠券' },
        },
        {
          path: 'coupons/:id/distribute',
          name: 'coupon-distribute',
          component: () => import('@/views/coupons/CouponDistributeView.vue'),
          meta: { title: '发放优惠券' },
        },
        // 分销管理
        {
          path: 'distribution/distributors',
          name: 'distributors',
          component: () => import('@/views/distribution/DistributorsView.vue'),
          meta: { title: '分销商管理' },
        },
        {
          path: 'distribution/distributors/:id',
          name: 'distributor-detail',
          component: () => import('@/views/distribution/DistributorDetailView.vue'),
          meta: { title: '分销商详情' },
        },
        // 设置
        {
          path: 'settings/customer-service',
          name: 'customer-service',
          component: () => import('@/views/settings/CustomerServiceView.vue'),
          meta: { title: '客服配置' },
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
