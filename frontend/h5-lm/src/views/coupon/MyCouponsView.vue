<template>
  <div class="my-coupons-page">
    <!-- Tab 切换 -->
    <van-tabs v-model:active="activeTab" sticky @change="onTabChange">
      <van-tab title="未使用" name="unused" />
      <van-tab title="已使用" name="used" />
      <van-tab title="已过期" name="expired" />
    </van-tabs>

    <!-- 优惠券列表 -->
    <van-pull-refresh v-model="refreshing" @refresh="onRefresh">
      <van-list
        v-model:loading="loading"
        :finished="finished"
        :finished-text="coupons.length > 0 ? '没有更多了' : ''"
        @load="onLoad"
      >
        <div v-if="coupons.length === 0 && !loading" class="empty-state">
          <van-empty :description="emptyText" />
        </div>

        <div v-else class="coupon-cards">
          <div
            v-for="coupon in coupons"
            :key="coupon.id"
            class="coupon-card"
            :class="{ disabled: coupon.status !== 'unused' }"
          >
            <div class="coupon-left">
              <!-- 状态标记覆盖在左侧区域 -->
              <div class="status-overlay" v-if="coupon.status !== 'unused'">
                {{ formatUserCouponStatus(coupon.status).text }}
              </div>
              <div class="coupon-value">
                <template v-if="coupon.coupon?.coupon_type === 'percentage_off'">
                  <span class="value">{{ coupon.coupon.discount_rate }}</span>
                  <span class="unit">折</span>
                </template>
                <template v-else>
                  <span class="symbol">¥</span>
                  <span class="value">{{ coupon.coupon?.discount_amount }}</span>
                </template>
              </div>
              <div class="coupon-condition">
                {{ formatMinAmount(coupon.coupon!) }}
              </div>
              <van-tag v-if="coupon.coupon_snapshot?.scope_type" class="coupon-scope-tag">{{ formatScopeType(coupon.coupon_snapshot.scope_type) }}</van-tag>
            </div>
            
            <div class="coupon-right">
              <div class="coupon-name">{{ coupon.coupon?.name }}</div>
              <div class="coupon-desc" v-if="coupon.coupon?.description">
                {{ coupon.coupon.description }}
              </div>
              <div class="coupon-validity">
                {{ formatDate(coupon.valid_from) }} - {{ formatDate(coupon.valid_until) }}
              </div>
            </div>
          </div>
        </div>
      </van-list>
    </van-pull-refresh>

    <!-- 底部链接 -->
    <div class="bottom-link">
      <router-link :to="{ name: 'coupons' }">领取更多优惠券 ></router-link>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed } from 'vue'
import { showToast } from 'vant'
import {
  getMyCoupons,
  formatMinAmount,
  formatUserCouponStatus,
  formatScopeType,
  type UserCoupon,
  type UserCouponStatus,
} from '@/api/coupon'

const activeTab = ref<UserCouponStatus>('unused')
const coupons = ref<UserCoupon[]>([])
const loading = ref(false)
const finished = ref(false)
const refreshing = ref(false)
const page = ref(1)

const emptyText = computed(() => {
  switch (activeTab.value) {
    case 'unused':
      return '暂无可用优惠券'
    case 'used':
      return '暂无已使用的优惠券'
    case 'expired':
      return '暂无已过期的优惠券'
    default:
      return '暂无优惠券'
  }
})

// 切换 Tab
const onTabChange = () => {
  coupons.value = []
  page.value = 1
  finished.value = false
  loading.value = true
  onLoad()
}

// 加载数据
const onLoad = async () => {
  try {
    const { data } = await getMyCoupons({
      status: activeTab.value,
      page: page.value,
      per_page: 20,
    })
    
    if (refreshing.value) {
      coupons.value = data.data.user_coupons
      refreshing.value = false
    } else {
      coupons.value.push(...data.data.user_coupons)
    }
    
    page.value++
    loading.value = false
    
    if (data.data.user_coupons.length < 20) {
      finished.value = true
    }
  } catch (error: any) {
    loading.value = false
    showToast(error.response?.data?.message || '加载失败')
  }
}

// 刷新
const onRefresh = () => {
  page.value = 1
  finished.value = false
  onLoad()
}

// 格式化日期
const formatDate = (dateStr: string | null) => {
  if (!dateStr) return ''
  return `${dateStr.slice(0, 4)}/${parseInt(dateStr.slice(5, 7))}/${parseInt(dateStr.slice(8, 10))}`
}
</script>

<style scoped>
.my-coupons-page {
  min-height: 100vh;
  background: #f5f5f5;
  /* 给底部链接留空间（含安全区域） */
  padding-bottom: calc(60px + constant(safe-area-inset-bottom));
  padding-bottom: calc(60px + env(safe-area-inset-bottom));
}

.empty-state {
  padding: 40px 0;
}

.coupon-cards {
  padding: 12px;
}

.coupon-card {
  display: flex;
  align-items: stretch;
  background: #fff;
  border-radius: 8px;
  margin-bottom: 10px;
  overflow: hidden;
  position: relative;
  box-shadow: 0 1px 4px rgba(0, 0, 0, 0.04);
}

.coupon-card.disabled {
  opacity: 0.6;
}

.coupon-card.disabled .coupon-left {
  background: linear-gradient(135deg, #999 0%, #666 100%);
}

.coupon-left {
  width: 88px;
  padding: 12px 8px;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  background: linear-gradient(135deg, #ff6b6b 0%, #ee5a24 100%);
  color: #fff;
  flex-shrink: 0;
  position: relative;
  overflow: hidden;
}

.status-overlay {
  position: absolute;
  inset: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  background: rgba(0, 0, 0, 0.45);
  color: #fff;
  font-size: 12px;
  font-weight: 500;
  letter-spacing: 2px;
}

.coupon-value {
  display: flex;
  align-items: baseline;
  justify-content: center;
}

.coupon-value .symbol {
  font-size: 12px;
  font-weight: 500;
}

.coupon-value .value {
  font-size: 26px;
  font-weight: bold;
  line-height: 1;
}

.coupon-value .unit {
  font-size: 12px;
  font-weight: 500;
  margin-left: 2px;
}

.coupon-condition {
  font-size: 10px;
  margin-top: 4px;
  opacity: 0.9;
}

.coupon-scope-tag {
  margin-top: 6px;
  color: #fff !important;
  background: rgba(255, 255, 255, 0.25) !important;
  border: none !important;
  font-size: 10px;
}

.coupon-right {
  flex: 1;
  padding: 10px 12px;
  min-width: 0;
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.coupon-name {
  font-size: 14px;
  font-weight: 500;
  color: #1a1a1a;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  margin-bottom: 4px;
}

.coupon-desc {
  font-size: 11px;
  color: #999;
  margin-bottom: 3px;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.coupon-validity {
  font-size: 11px;
  color: #999;
}

.bottom-link {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  padding: 12px 16px;
  /* iOS 安全区域适配 */
  padding-bottom: calc(12px + constant(safe-area-inset-bottom));
  padding-bottom: calc(12px + env(safe-area-inset-bottom));
  background: #fff;
  text-align: center;
  border-top: 1px solid #eee;
}

.bottom-link a {
  color: #1989fa;
  font-size: 14px;
  text-decoration: none;
}
</style>
