<template>
  <van-popup v-model:show="visible" position="bottom" round safe-area-inset-bottom>
    <div class="coupon-picker">
      <div class="picker-header">
        <span>选择优惠券</span>
        <van-icon name="cross" @click="close" />
      </div>
      <div class="coupon-list">
        <!-- 不使用优惠券 -->
        <div
          class="coupon-item"
          :class="{ active: !selectedId }"
          @click="select(null)"
        >
          <div class="coupon-item-info">
            <div class="coupon-item-name">不使用优惠券</div>
          </div>
          <van-icon v-if="!selectedId" name="success" size="20" color="var(--primary-color)" />
        </div>

        <!-- 可用优惠券 -->
        <div
          v-for="coupon in coupons"
          :key="coupon.id"
          class="coupon-item"
          :class="{ active: selectedId === coupon.id }"
          @click="select(coupon)"
        >
          <div class="coupon-item-left">
            <div class="coupon-item-value">
              <template v-if="coupon.coupon_snapshot?.coupon_type === 'percentage_off'">
                {{ coupon.coupon_snapshot?.discount_rate }}折
              </template>
              <template v-else>
                ¥{{ coupon.coupon_snapshot?.discount_amount }}
              </template>
            </div>
            <div class="coupon-item-condition">
              {{ formatCondition(coupon) }}
            </div>
          </div>
          <div class="coupon-item-info">
            <div class="coupon-item-name">{{ coupon.coupon_snapshot?.name }}</div>
            <div class="coupon-item-validity">
              {{ formatValidity(coupon) }}
            </div>
          </div>
          <van-icon v-if="selectedId === coupon.id" name="success" size="20" color="var(--primary-color)" />
        </div>

        <van-empty v-if="coupons.length === 0" description="暂无可用优惠券" />
      </div>
    </div>
  </van-popup>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import type { UserCoupon } from '@/api/coupon'

interface Props {
  modelValue: boolean
  coupons: UserCoupon[]
  selectedId?: number | null
}

const props = defineProps<Props>()
const emit = defineEmits<{
  'update:modelValue': [value: boolean]
  'select': [coupon: UserCoupon | null]
}>()

const visible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

const close = () => {
  visible.value = false
}

const select = (coupon: UserCoupon | null) => {
  emit('select', coupon)
  close()
}

const formatCondition = (coupon: UserCoupon): string => {
  const minAmount = coupon.coupon_snapshot?.min_amount
  if (!minAmount || minAmount <= 0) {
    return '无门槛'
  }
  return `满${minAmount}元可用`
}

const formatValidity = (coupon: UserCoupon): string => {
  if (!coupon.valid_until) return ''
  return `有效期至 ${parseInt(coupon.valid_until.slice(5, 7))}/${parseInt(coupon.valid_until.slice(8, 10))}`
}
</script>

<style scoped lang="scss">
.coupon-picker {
  max-height: 70vh;
  display: flex;
  flex-direction: column;

  .picker-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 16px;
    border-bottom: 1px solid var(--border-color);
    font-size: 16px;
    font-weight: 500;

    .van-icon {
      font-size: 20px;
      color: var(--text-color-secondary);
    }
  }

  .coupon-list {
    flex: 1;
    overflow-y: auto;
    padding: 12px;
  }

  .coupon-item {
    display: flex;
    align-items: center;
    background: #fff;
    border: 1px solid #eee;
    border-radius: 8px;
    padding: 12px;
    margin-bottom: 12px;

    &.active {
      border-color: var(--primary-color);
    }
  }

  .coupon-item-left {
    width: 80px;
    text-align: center;
    padding-right: 12px;
    border-right: 1px dashed #eee;
    margin-right: 12px;
  }

  .coupon-item-value {
    font-size: 18px;
    font-weight: bold;
    color: #ee0a24;
  }

  .coupon-item-condition {
    font-size: 11px;
    color: #999;
    margin-top: 4px;
  }

  .coupon-item-info {
    flex: 1;
  }

  .coupon-item-name {
    font-size: 14px;
    color: #333;
    font-weight: 500;
  }

  .coupon-item-validity {
    font-size: 12px;
    color: #999;
    margin-top: 4px;
  }
}
</style>
