import { createRouter, createWebHistory } from 'vue-router'

const router = createRouter({
  history: createWebHistory('/'),
  routes: [
    {
      path: '/',
      component: () => import('@/layouts/TabBarLayout.vue'),
      children: [
        {
          path: '',
          name: 'home',
          component: () => import('@/views/home/HomeView.vue'),
          meta: { title: '首页', hideNavBar: true }
        },
        {
          path: 'discover',
          name: 'discover',
          component: () => import('@/views/discover/DiscoverView.vue'),
          meta: { title: '发现', hideNavBar: true }
        },
        {
          path: 'category',
          name: 'category',
          component: () => import('@/views/category/CategoryView.vue'),
          meta: { title: '分类', hideNavBar: true }
        },
        {
          path: '/cart',
          name: 'cart',
          component: () => import('@/views/cart/CartView.vue'),
          meta: { title: '购物车', hideNavBar: true }
        },
        {
          path: 'profile',
          name: 'profile',
          component: () => import('@/views/profile/ProfileView.vue'),
          meta: { title: '我的', hideNavBar: true }
        }
      ]
    },
    // 带导航栏的页面使用 DefaultLayout
    {
      path: '/',
      component: () => import('@/layouts/DefaultLayout.vue'),
      children: [
        {
          path: '/address',
          name: 'address-list',
          component: () => import('@/views/address/AddressListView.vue'),
          meta: { title: '收货地址', requiresAuth: true }
        },
        {
          path: '/address/edit/:id?',
          name: 'address-edit',
          component: () => import('@/views/address/AddressEditView.vue'),
          meta: { title: '编辑地址', requiresAuth: true }
        },
        {
          path: '/after-sale',
          name: 'after-sale-list',
          component: () => import('@/views/afterSale/AfterSaleListView.vue'),
          meta: { title: '售后服务', requiresAuth: true, backTo: 'profile' }
        },
        {
          path: '/after-sale/apply',
          name: 'after-sale-apply',
          component: () => import('@/views/afterSale/AfterSaleApplyView.vue'),
          meta: { title: '申请售后', requiresAuth: true }
        },
        {
          path: '/after-sale/detail/:ticketNo',
          name: 'after-sale-detail',
          component: () => import('@/views/afterSale/AfterSaleDetailView.vue'),
          meta: { title: '售后详情', requiresAuth: true }
        },
        {
          path: '/search',
          name: 'search',
          component: () => import('@/views/search/SearchView.vue'),
          meta: { title: '搜索' }
        },
        {
          path: '/orders',
          name: 'orders',
          component: () => import('@/views/order/OrderListView.vue'),
          meta: { title: '我的订单', requiresAuth: true, backTo: 'profile' }
        },
        {
          path: '/login',
          name: 'login',
          component: () => import('@/views/auth/LoginView.vue'),
          meta: { title: '登录' }
        },
        {
          path: '/checkout',
          name: 'checkout',
          component: () => import('@/views/checkout/CheckoutView.vue'),
          meta: { title: '确认订单', requiresAuth: true }
        },
        {
          path: '/order/:orderNo',
          name: 'order-detail',
          component: () => import('@/views/order/OrderDetailView.vue'),
          meta: { title: '订单详情', requiresAuth: true }
        },
        {
          path: '/payment-success',
          name: 'payment-success',
          component: () => import('@/views/order/PaymentSuccessView.vue'),
          meta: { title: '支付成功', requiresAuth: true }
        },
        {
          path: '/product/:id',
          name: 'product-detail',
          component: () => import('@/views/product/ProductDetailView.vue'),
          meta: { title: '商品详情' }
        },
        {
          path: '/venue/:id',
          name: 'venue-products',
          component: () => import('@/views/venue/VenueProductsView.vue'),
          meta: { title: '会场商品' }
        },
        {
          path: '/coupons',
          name: 'coupons',
          component: () => import('@/views/coupon/CouponListView.vue'),
          meta: { title: '领取优惠券', backTo: 'profile' }
        },
        {
          path: '/my-coupons',
          name: 'my-coupons',
          component: () => import('@/views/coupon/MyCouponsView.vue'),
          meta: { title: '我的优惠券', requiresAuth: true, backTo: 'profile' }
        },
        // 分销中心
        {
          path: '/distribution',
          name: 'distribution-center',
          component: () => import('@/views/distributor/DistributionCenterView.vue'),
          meta: { title: '分销中心', requiresAuth: true, backTo: 'profile' }
        },
        {
          path: '/distribution/commissions',
          name: 'distributor-commissions',
          component: () => import('@/views/distributor/CommissionsView.vue'),
          meta: { title: '佣金记录', requiresAuth: true }
        },
        {
          path: '/distribution/team',
          name: 'distributor-team',
          component: () => import('@/views/distributor/TeamView.vue'),
          meta: { title: '我的团队', requiresAuth: true }
        },
        {
          path: '/invite/:code',
          name: 'invite',
          component: () => import('@/views/distributor/InviteView.vue'),
          meta: { title: '邀请加入' }
        },
      ]
    },
    // 第三方嵌入入口（无布局，自动登录后跳转）
    {
      path: '/embed',
      name: 'embed',
      component: () => import('@/views/embed/EmbedView.vue'),
      meta: { title: '正在跳转...' }
    },
    // 404 页面
    {
      path: '/:pathMatch(.*)*',
      name: 'not-found',
      component: () => import('@/views/NotFoundView.vue'),
      meta: { title: '页面未找到' }
    }
  ],
  scrollBehavior(_to, _from, savedPosition) {
    if (savedPosition) {
      return savedPosition
    } else {
      return { top: 0 }
    }
  }
})

// 路由守卫
router.beforeEach((to, _from, next) => {
  // 设置页面标题
  // const appTitle = (window as any).APP_CONFIG?.pageTitle
  // if (to.meta.title) {
  //   document.title = `${to.meta.title} - ${appTitle}`
  // } else {
  //   document.title = appTitle
  // }
  
  // 检查是否需要登录
  if (to.meta.requiresAuth) {
    const authStore = localStorage.getItem('h5_auth')
    if (!authStore) {
      next({ name: 'login', query: { redirect: to.fullPath } })
      return
    }
  }
  
  next()
})

// 记录上一个路由的 backTo 信息，用于 popstate 回退处理
let previousBackTo: string | null = null
let isNavigatingBack = false

router.beforeEach((to, from, next) => {
  // 记录离开页面的 backTo（在路由变化前记录）
  previousBackTo = (from.meta.backTo as string) || null
  next()
})

// 监听浏览器回退事件，处理带 backTo 的页面
window.addEventListener('popstate', () => {
  // 标记正在回退
  isNavigatingBack = true
  
  // 在下一个事件循环中检查是否需要重定向
  setTimeout(() => {
    // 如果离开的页面有 backTo 配置，且确实是回退操作，则跳转到指定页面
    if (isNavigatingBack && previousBackTo) {
      const backTo = previousBackTo
      previousBackTo = null
      isNavigatingBack = false
      router.replace({ name: backTo })
    }
    isNavigatingBack = false
  }, 0)
})

export default router
