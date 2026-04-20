<template>
  <div class="profile-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 用户信息 -->
      <div class="user-section" @click="goLogin">
      <div class="user-avatar">
        <van-image 
          v-if="isLoggedIn" 
          :src="user?.avatar || defaultAvatar" 
          fit="cover" 
          round 
          class="avatar-img" 
        />
        <van-icon v-else name="user-o" class="avatar-icon" />
      </div>
      <div class="user-info">
        <template v-if="isLoggedIn">
          <div class="user-name">{{ user?.name || '用户' }}</div>
          <div class="user-phone">{{ user?.phone }}</div>
        </template>
        <template v-else>
          <div class="login-text">点击登录</div>
        </template>
      </div>
      <van-icon name="arrow" class="arrow-icon" />
    </div>

    <!-- 订单入口 -->
    <div class="order-section">
      <div class="section-header">
        <span class="section-title">我的订单</span>
        <span class="section-more" @click="goOrders()">
          全部订单
          <van-icon name="arrow" />
        </span>
      </div>
      <div class="order-grid">
        <div class="order-item" @click="goOrders('pending_payment')">
          <van-icon name="credit-pay" class="order-icon" />
          <span>待付款</span>
        </div>
        <div class="order-item" @click="goOrders('paid')">
          <van-icon name="tosend" class="order-icon" />
          <span>待发货</span>
        </div>
        <div class="order-item" @click="goOrders('shipped')">
          <van-icon name="logistics" class="order-icon" />
          <span>待收货</span>
        </div>
        <div class="order-item" @click="goAfterSale">
          <van-icon name="exchange" class="order-icon" />
          <span>售后</span>
        </div>
      </div>
    </div>

    <!-- 功能列表 -->
    <div style="">
      <van-cell-group inset>
        <van-cell v-if="isDistributor" title="分销中心" icon="share-o" is-link @click="goDistribution" />
        <van-cell title="我的优惠券" icon="coupon-o" is-link @click="goMyCoupons" />
        <van-cell title="领取优惠券" icon="gift-o" is-link @click="goCoupons" />
        <van-cell title="收货地址" icon="location-o" is-link @click="goAddress" />
        <van-cell title="联系客服" icon="service-o" is-link @click="contactService" />
        <van-cell title="关于我们" icon="info-o" is-link @click="goAbout" />
      </van-cell-group>
    </div>

    <!-- 退出登录（小程序环境不显示） -->
    <div v-if="isLoggedIn && !isMiniProgram" class="logout-section">
      <van-button block plain type="default" @click="handleLogout">
        退出登录
      </van-button>
    </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import { useAuthStore } from '@/stores/auth'
import { contactCustomerService } from '@/api/customerService'
import { isWechatMiniProgram } from '@/utils/wechat'

const router = useRouter()
const authStore = useAuthStore()

const isMiniProgram = isWechatMiniProgram()

const defaultAvatar = 'https://fastly.jsdelivr.net/npm/@vant/assets/cat.jpeg'

const isLoggedIn = computed(() => authStore.isLoggedIn)
const isDistributor = computed(() => authStore.isDistributor)
const user = computed(() => authStore.user)

// 去登录
const goLogin = () => {
  if (!isLoggedIn.value) {
    router.push({ name: 'login' })
  }
}

// 去订单列表
const goOrders = (status?: string) => {
  if (!isLoggedIn.value) {
    router.push({ name: 'login', query: { redirect: '/orders' } })
    return
  }
  router.push({ name: 'orders', query: status ? { status } : {} })
}

// 去售后
const goAfterSale = () => {
  if (!isLoggedIn.value) {
    router.push({ name: 'login', query: { redirect: '/after-sale' } })
    return
  }
  router.push({ name: 'after-sale-list' })
}

// 去收货地址
const goAddress = () => {
  if (!isLoggedIn.value) {
    router.push({ name: 'login', query: { redirect: '/address' } })
    return
  }
  router.push({ name: 'address-list' })
}

// 我的优惠券
const goMyCoupons = () => {
  if (!isLoggedIn.value) {
    router.push({ name: 'login', query: { redirect: '/my-coupons' } })
    return
  }
  router.push({ name: 'my-coupons' })
}

// 分销中心
const goDistribution = () => {
  if (!isLoggedIn.value) {
    router.push({ name: 'login', query: { redirect: '/distribution' } })
    return
  }
  router.push({ name: 'distribution-center' })
}

// 领取优惠券
const goCoupons = () => {
  router.push({ name: 'coupons' })
}

// 联系客服
const contactService = () => {
  contactCustomerService()
}

// 关于我们
const goAbout = () => {
  showToast('禄鸣商城 v1.0.0')
}

// 退出登录
const handleLogout = async () => {
  try {
    await showConfirmDialog({
      title: '确认退出',
      message: '确定要退出登录吗？',
    })
    authStore.logout()
    showToast('已退出登录')
  } catch {
    // 取消
  }
}
</script>

<style scoped lang="scss">
.profile-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
}

.user-section {
  display: flex;
  align-items: center;
  padding: 24px 16px;
  background: linear-gradient(135deg, #1989fa 0%, #0076e4 100%);
  color: #fff;
  
  .user-avatar {
    width: 60px;
    height: 60px;
    border-radius: 50%;
    background-color: rgba(255, 255, 255, 0.2);
    display: flex;
    align-items: center;
    justify-content: center;
    margin-right: 12px;
    
    .avatar-img {
      width: 100%;
      height: 100%;
    }
    
    .avatar-icon {
      font-size: 32px;
    }
  }
  
  .user-info {
    flex: 1;
    
    .user-name {
      font-size: 18px;
      font-weight: 500;
      margin-bottom: 4px;
    }
    
    .user-phone {
      font-size: 14px;
      opacity: 0.8;
    }
    
    .login-text {
      font-size: 16px;
    }
  }
  
  .arrow-icon {
    font-size: 16px;
    opacity: 0.8;
  }
}

.order-section {
  background-color: #fff;
  margin: 12px;
  border-radius: 8px;
  padding: 12px;
  
  .section-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 12px;
    
    .section-title {
      font-size: 15px;
      font-weight: 500;
    }
    
    .section-more {
      font-size: 12px;
      color: var(--text-color-secondary);
      display: flex;
      align-items: center;
    }
  }
  
  .order-grid {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 8px;
    
    .order-item {
      display: flex;
      flex-direction: column;
      align-items: center;
      padding: 8px;
      
      .order-icon {
        font-size: 24px;
        color: var(--primary-color);
        margin-bottom: 4px;
      }
      
      span {
        font-size: 12px;
        color: var(--text-color);
      }
    }
  }
}

.logout-section {
  padding: 24px 16px;
}
</style>
