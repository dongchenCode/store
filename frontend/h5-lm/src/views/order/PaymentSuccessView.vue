<template>
  <div class="payment-success-page">
    <!-- 成功图标和提示 -->
    <div class="success-section">
      <div class="success-icon">
        <van-icon name="checked" />
      </div>
      <h2 class="success-title">支付成功</h2>
      <p class="success-amount">¥{{ amount }}</p>
    </div>

    <!-- 订单信息 -->
    <div class="order-info">
      <van-cell-group inset>
        <van-cell title="订单编号" :value="orderNo" />
        <van-cell title="支付时间" :value="payTime" />
      </van-cell-group>
    </div>

    <!-- 操作按钮 -->
    <div class="action-section">
      <van-button 
        type="primary" 
        block 
        round 
        @click="goToOrderDetail"
      >
        查看订单详情
      </van-button>
      <van-button 
        plain 
        block 
        round 
        class="continue-btn"
        @click="goToHome"
      >
        继续购物
      </van-button>
    </div>

    <!-- 推荐商品（可选） -->
    <div class="recommend-section">
      <div class="section-header">
        <span class="section-title">为您推荐</span>
      </div>
      <div class="recommend-tips">
        <van-icon name="smile-o" />
        <span>感谢您的购买，祝您购物愉快！</span>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'

const route = useRoute()
const router = useRouter()

// 从路由参数获取订单信息
const orderNo = computed(() => route.query.orderNo as string || '')
const amount = computed(() => route.query.amount as string || '0.00')
const payTime = computed(() => {
  const time = route.query.payTime as string
  if (time) return time
  // 默认当前时间
  const now = new Date()
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')} ${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`
})

// 查看订单详情
const goToOrderDetail = () => {
  router.replace({ name: 'order-detail', params: { orderNo: orderNo.value } })
}

// 继续购物（返回首页）
const goToHome = () => {
  router.replace({ name: 'home' })
}
</script>

<style scoped lang="scss">
.payment-success-page {
  min-height: 100vh;
  background-color: var(--background-color);
  padding-bottom: 20px;
}

.success-section {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 40px 20px 30px;
  background: linear-gradient(135deg, var(--primary-color) 0%, #0d6efd 100%);
  color: #fff;
  
  .success-icon {
    width: 80px;
    height: 80px;
    border-radius: 50%;
    background-color: rgba(255, 255, 255, 0.2);
    display: flex;
    align-items: center;
    justify-content: center;
    margin-bottom: 16px;
    
    .van-icon {
      font-size: 48px;
    }
  }
  
  .success-title {
    font-size: 22px;
    font-weight: 500;
    margin: 0 0 8px 0;
  }
  
  .success-amount {
    font-size: 28px;
    font-weight: 600;
    margin: 0;
  }
}

.order-info {
  margin: 16px 0;
}

.action-section {
  padding: 20px 16px;
  
  .van-button {
    margin-bottom: 12px;
    
    &:last-child {
      margin-bottom: 0;
    }
  }
  
  .continue-btn {
    color: var(--primary-color);
    border-color: var(--primary-color);
  }
}

.recommend-section {
  margin: 16px;
  background-color: #fff;
  border-radius: 8px;
  overflow: hidden;
  
  .section-header {
    padding: 16px;
    border-bottom: 1px solid #f5f5f5;
    
    .section-title {
      font-size: 15px;
      font-weight: 500;
      color: var(--text-color);
    }
  }
  
  .recommend-tips {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 40px 16px;
    color: var(--text-color-secondary);
    font-size: 14px;
    
    .van-icon {
      font-size: 20px;
      color: #ffc107;
    }
  }
}
</style>
