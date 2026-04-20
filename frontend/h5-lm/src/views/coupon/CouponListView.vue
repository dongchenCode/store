<template>
  <div class="coupon-list-page">
    <!-- 可领取的优惠券 -->
    <van-pull-refresh v-model="refreshing" @refresh="onRefresh">
      <van-list
        v-model:loading="loading"
        :finished="finished"
        :finished-text="coupons.length > 0 ? '没有更多了' : ''"
        @load="onLoad"
      >
        <div v-if="coupons.length === 0 && !loading" class="empty-state">
          <van-empty description="暂无可领取的优惠券" />
        </div>

        <div v-else class="coupon-cards">
          <div
            v-for="coupon in coupons"
            :key="coupon.id"
            class="coupon-card"
            :class="{ disabled: !coupon.can_receive }"
          >
            <div class="coupon-left">
              <div class="coupon-value">
                <template v-if="coupon.coupon_type === 'percentage_off'">
                  <span class="value">{{ coupon.discount_rate }}</span>
                  <span class="unit">折</span>
                </template>
                <template v-else>
                  <span class="symbol">¥</span>
                  <span class="value">{{ coupon.discount_amount }}</span>
                </template>
              </div>
              <div class="coupon-condition">{{ formatMinAmount(coupon) }}</div>
              <van-tag class="coupon-scope-tag">{{ coupon.scope_type_text || formatScopeType(coupon.scope_type) }}</van-tag>
            </div>
            
            <div class="coupon-right">
              <div class="coupon-name">{{ coupon.name }}</div>
              <div class="coupon-desc" v-if="coupon.description">{{ coupon.description }}</div>
              <div class="coupon-validity">
                <template v-if="coupon.validity_type === 'fixed_period'">
                  {{ formatDate(coupon.valid_from) }} - {{ formatDate(coupon.valid_until) }}
                </template>
                <template v-else>
                  领取后 {{ coupon.valid_days }} 天内有效
                </template>
              </div>
              <div class="coupon-limit" v-if="coupon.per_user_limit">
                每人限领{{ coupon.per_user_limit }}张
                <span v-if="coupon.user_received_count > 0">（已领{{ coupon.user_received_count }}张）</span>
              </div>
            </div>

            <!-- 已领取标记 -->
            <div v-if="!coupon.can_receive" class="receive-status received">
              <span>已</span>
              <span>领</span>
              <span>取</span>
            </div>

            <!-- 领取按钮 -->
            <div 
              v-else 
              class="receive-status can-receive"
              :class="{ loading: receivingId === coupon.id }"
              @click="handleReceive(coupon)"
            >
              <template v-if="receivingId === coupon.id">
                <van-loading size="16" color="#fff" />
              </template>
              <template v-else>
                <span>立</span>
                <span>即</span>
                <span>领</span>
                <span>取</span>
              </template>
            </div>
          </div>
        </div>
      </van-list>
    </van-pull-refresh>

    <!-- 底部链接 -->
    <div class="bottom-link">
      <router-link :to="{ name: 'my-coupons' }">查看我的优惠券 ></router-link>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { showToast, showSuccessToast } from 'vant'
import {
  getCoupons,
  receiveCoupon,
  formatMinAmount,
  formatScopeType,
  type Coupon,
} from '@/api/coupon'

const coupons = ref<Coupon[]>([])
const loading = ref(false)
const finished = ref(false)
const refreshing = ref(false)
const receivingId = ref<number | null>(null)
const page = ref(1)

// 加载数据
const onLoad = async () => {
  try {
    const { data } = await getCoupons({ page: page.value, per_page: 20 })
    
    if (refreshing.value) {
      coupons.value = data.data.coupons
      refreshing.value = false
    } else {
      coupons.value.push(...data.data.coupons)
    }
    
    page.value++
    loading.value = false
    
    if (data.data.coupons.length < 20) {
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
  return `${parseInt(dateStr.slice(5, 7))}/${parseInt(dateStr.slice(8, 10))}`
}

// 领取优惠券
const handleReceive = async (coupon: Coupon) => {
  if (!coupon.can_receive) return
  
  receivingId.value = coupon.id
  try {
    await receiveCoupon(coupon.id)
    showSuccessToast('领取成功')
    
    // 更新优惠券状态
    const target = coupons.value.find(c => c.id === coupon.id)
    if (target) {
      // 增加已领取数量
      target.user_received_count = (target.user_received_count || 0) + 1
      
      // 检查是否达到限制
      if (target.per_user_limit && target.user_received_count >= target.per_user_limit) {
        target.can_receive = false
      }
      
      // 减少剩余数量
      if (target.remaining_quantity !== null) {
        target.remaining_quantity--
        if (target.remaining_quantity <= 0) {
          // 库存为 0，从列表移除
          const index = coupons.value.findIndex(c => c.id === coupon.id)
          if (index > -1) {
            coupons.value.splice(index, 1)
          }
        }
      }
    }
  } catch (error: any) {
    showToast(error.response?.data?.message || '领取失败')
  } finally {
    receivingId.value = null
  }
}
</script>

<style scoped>
.coupon-list-page {
  min-height: 100vh;
  background: #f5f5f5;
  /* 给底部链接留空间（含安全区域） */
  padding-bottom: calc(60px + constant(safe-area-inset-bottom));
  padding-bottom: calc(60px + env(safe-area-inset-bottom));
}

.section-title {
  padding: 12px 16px 8px;
  font-size: 14px;
  font-weight: 500;
  color: #333;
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
  padding-right: 60px; /* 为右侧领取状态区域留空间 */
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

.coupon-limit {
  font-size: 10px;
  color: #ff6b6b;
  margin-top: 2px;
}

/* 领取状态区域 */
.receive-status {
  position: absolute;
  right: 0;
  top: 0;
  bottom: 0;
  width: 52px;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  font-size: 12px;
  font-weight: 500;
  letter-spacing: 2px;
  border-left: 1px dashed #e8e8e8;
}

.receive-status.can-receive {
  background: linear-gradient(135deg, #ff6b6b 0%, #ee5a24 100%);
  color: #fff;
  cursor: pointer;
  transition: all 0.2s ease;
}

.receive-status.can-receive:active:not(.loading) {
  opacity: 0.85;
}

.receive-status.can-receive.loading {
  background: #ccc;
}

.receive-status.received {
  background: #f5f5f5;
  color: #999;
}

.receive-status span {
  line-height: 1.4;
}

/* 禁用状态的优惠券卡片 */
.coupon-card.disabled {
  opacity: 0.75;
}

.coupon-card.disabled .coupon-left {
  background: linear-gradient(135deg, #bbb 0%, #999 100%);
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
