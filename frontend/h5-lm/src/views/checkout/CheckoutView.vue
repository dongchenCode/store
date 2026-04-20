<template>
  <div class="checkout-page">
    <div class="scroll-content">
      <!-- 收货地址 -->
      <div class="address-section" @click="showAddressPicker = true">
        <template v-if="selectedAddress">
          <div class="address-info">
            <div class="address-header">
              <span class="name">{{ selectedAddress.name }}</span>
              <span class="phone">{{ selectedAddress.phone }}</span>
              <van-tag v-if="selectedAddress.is_default" type="primary" size="medium">默认</van-tag>
            </div>
            <div class="address-detail">
              {{ selectedAddress.province }}{{ selectedAddress.city }}{{ selectedAddress.district }}{{ selectedAddress.detail }}
            </div>
          </div>
          <van-icon name="arrow" />
        </template>
        <template v-else>
          <div class="no-address">
            <van-icon name="add-o" />
            <span>请选择收货地址</span>
          </div>
          <van-icon name="arrow" />
        </template>
      </div>

      <!-- 商品列表 -->
      <div class="goods-section">
        <div class="section-title">商品清单</div>
        <div class="goods-list">
          <div v-for="item in checkoutItems" :key="item.id" class="goods-item">
            <van-image :src="item.image" fit="cover" class="goods-image">
              <template #error>
                <div class="image-placeholder">
                  <van-icon name="photo-o" />
                </div>
              </template>
            </van-image>
            <div class="goods-info">
              <div class="goods-name text-ellipsis-2">{{ item.name }}</div>
              <div v-if="item.skuName" class="goods-sku">{{ item.skuName }}</div>
              <div class="goods-bottom">
                <div class="goods-price-wrapper">
                  <span class="goods-price">¥{{ item.effectivePrice }}</span>
                  <span v-if="item.onPromotion && item.price" class="goods-original-price">¥{{ item.price }}</span>
                  <van-tag v-if="item.onPromotion" type="danger" size="medium">{{ item.promotionTag || '促销' }}</van-tag>
                </div>
                <span class="goods-quantity">x{{ item.quantity }}</span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- 订单备注 -->
      <div class="remark-section">
        <van-field
          v-model="remark"
          label="订单备注"
          type="textarea"
          placeholder="选填，请输入订单备注"
          rows="2"
          autosize
          maxlength="200"
          show-word-limit
        />
      </div>

      <!-- 优惠券 -->
      <div class="coupon-section" @click="showCouponPicker = true">
        <div class="coupon-label">优惠券</div>
        <div class="coupon-value">
          <template v-if="selectedCoupon">
            <span class="coupon-discount">-¥{{ discountAmount.toFixed(2) }}</span>
            <span class="coupon-name">{{ selectedCoupon.coupon_snapshot?.name }}</span>
          </template>
          <template v-else-if="availableCoupons.length > 0">
            <span class="coupon-available">{{ availableCoupons.length }}张可用</span>
          </template>
          <template v-else>
            <span class="coupon-none">暂无可用优惠券</span>
          </template>
        </div>
        <van-icon name="arrow" />
      </div>

      <!-- 不可发货提示 -->
      <div v-if="restrictedItems.length > 0" class="restricted-warning">
        <van-icon name="warning-o" />
        <div class="warning-content">
          <div class="warning-title">以下商品无法配送到当前地址：</div>
          <div v-for="item in restrictedItems" :key="item.id" class="warning-item">
            {{ item.name }}
          </div>
        </div>
      </div>

      <!-- 价格明细 -->
      <div class="price-section">
        <div class="price-row">
          <span>商品金额</span>
          <span>¥{{ productAmount.toFixed(2) }}</span>
        </div>
        <div class="price-row">
          <span>运费</span>
          <span>¥{{ shippingFee.toFixed(2) }}</span>
        </div>
        <div v-if="discountAmount > 0" class="price-row discount">
          <span>优惠券</span>
          <span>-¥{{ discountAmount.toFixed(2) }}</span>
        </div>
        <div class="price-row total">
          <span>合计</span>
          <span class="total-price">¥{{ totalAmount.toFixed(2) }}</span>
        </div>
      </div>
    </div>

    <!-- 底部提交栏 -->
    <div class="submit-bar">
      <div class="total-info">
        <span>合计：</span>
        <span class="total-amount">¥{{ totalAmount.toFixed(2) }}</span>
      </div>
      <van-button
        type="danger"
        round
        :loading="submitting"
        :disabled="!canSubmit"
        @click="submitOrder"
      >
        提交订单
      </van-button>
    </div>

    <!-- 地址选择弹窗 -->
    <AddressPicker
      v-model="showAddressPicker"
      :addresses="addressList"
      :selected-id="selectedAddress?.id"
      @select="chooseAddress"
    />

    <!-- 优惠券选择弹窗 -->
    <CouponPicker
      v-model="showCouponPicker"
      :coupons="availableCoupons"
      :selected-id="selectedCoupon?.id"
      @select="chooseCoupon"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRouter } from 'vue-router'
import { showToast, showConfirmDialog } from 'vant'
import addressApi from '@/api/address'
import orderApi from '@/api/order'
import { getAvailableCoupons, calculateDiscount, type UserCoupon } from '@/api/coupon'
import { useCartStore, type CartItem } from '@/stores/cart'
import AddressPicker, { type Address } from './components/AddressPicker.vue'
import CouponPicker from './components/CouponPicker.vue'

const router = useRouter()
const cartStore = useCartStore()

const checkoutItems = ref<CartItem[]>([])
const selectedAddress = ref<Address | null>(null)
const addressList = ref<Address[]>([])
const showAddressPicker = ref(false)
const remark = ref('')
const submitting = ref(false)

// 优惠券相关
const availableCoupons = ref<UserCoupon[]>([])
const selectedCoupon = ref<UserCoupon | null>(null)
const showCouponPicker = ref(false)

// 商品金额
const productAmount = computed(() => {
  return checkoutItems.value.reduce((sum, item) => {
    return sum + (item.effectivePrice || item.price) * item.quantity
  }, 0)
})

// 标准化省份名称（去除"省"、"市"、"自治区"等后缀）
const normalizeProvince = (province: string): string => {
  if (!province) return ''
  return province.replace(/省|市|自治区|特别行政区|壮族|回族|维吾尔/g, '')
}

// 运费计算
// 逻辑与后端保持一致：
// 1. 如果物流规则未启用，运费为 0（包邮）
// 2. 如果省份在 non_free_shipping 中，使用该省份的特定运费
// 3. 否则，检查包邮门槛：达到门槛则包邮，否则使用 default_shipping_fee
// 4. 多商品时累加各商品运费
const shippingFee = computed(() => {
  const province = selectedAddress.value?.province
  if (!province) return 0

  const normalizedProvince = normalizeProvince(province)
  let totalFee = 0

  // 按件计费辅助函数
  const applyItemsPerFee = (baseFee: number, quantity: number, rule: any) => {
    const itemsPerFee = Number(rule.items_per_fee) || 0
    if (itemsPerFee <= 0) return baseFee
    return Math.ceil(quantity / itemsPerFee) * baseFee
  }

  for (const item of checkoutItems.value) {
    const shippingRule = item.shippingRule
    
    // 物流规则未启用，该商品包邮
    if (!shippingRule?.enabled) continue

    const quantity = item.quantity || 1

    // 检查是否有该省份的特定运费（标准化省份名称后匹配）
    const nonFreeShipping = shippingRule.non_free_shipping || {}
    let matchedFee: number | null = null
    for (const [p, fee] of Object.entries(nonFreeShipping)) {
      if (normalizeProvince(p) === normalizedProvince) {
        matchedFee = Number(fee)
        break
      }
    }
    if (matchedFee !== null) {
      totalFee += applyItemsPerFee(matchedFee, quantity, shippingRule)
      continue
    }

    // 检查包邮门槛
    const threshold = shippingRule.free_shipping_threshold
    const defaultFee = Number(shippingRule.default_shipping_fee) || 0

    if (threshold && threshold > 0) {
      // 有包邮门槛，检查是否满足
      if (productAmount.value < threshold) {
        totalFee += applyItemsPerFee(defaultFee, quantity, shippingRule)
      }
      // 满足门槛则包邮，不增加运费
    } else if (defaultFee > 0) {
      // 没有门槛但有默认运费
      totalFee += applyItemsPerFee(defaultFee, quantity, shippingRule)
    }
    // 没有门槛也没有默认运费，该商品包邮
  }

  return Math.round(totalFee * 100) / 100
})

// 优惠金额
const discountAmount = computed(() => {
  if (!selectedCoupon.value || !selectedCoupon.value.coupon_snapshot) {
    return 0
  }
  return calculateDiscount(selectedCoupon.value.coupon_snapshot, productAmount.value)
})

// 总金额
const totalAmount = computed(() => {
  return Math.max(productAmount.value + shippingFee.value - discountAmount.value, 0)
})

// 检查不可发货的商品（省份在限制列表中）
const restrictedItems = computed(() => {
  const province = selectedAddress.value?.province
  if (!province) return []

  const normalizedProvince = normalizeProvince(province)
  return checkoutItems.value.filter(item => {
    const shippingRule = item.shippingRule
    if (!shippingRule?.enabled) return false
    
    const restrictedProvinces = shippingRule.restricted_provinces || []
    return restrictedProvinces.some((p: string) => normalizeProvince(p) === normalizedProvince)
  })
})

// 是否可以提交
const canSubmit = computed(() => {
  return selectedAddress.value && 
         checkoutItems.value.length > 0 && 
         restrictedItems.value.length === 0 &&
         !submitting.value
})

// 选中地址
const chooseAddress = (addr: Address) => {
  selectedAddress.value = addr
}

// 加载地址列表
const loadAddresses = async () => {
  try {
    const response = await addressApi.list()
    if (response.data.success) {
      addressList.value = response.data.data.addresses || []
      // 自动选中默认地址
      if (!selectedAddress.value) {
        const defaultAddr = addressList.value.find(a => a.is_default)
        if (defaultAddr) {
          selectedAddress.value = defaultAddr
        } else if (addressList.value.length > 0) {
          selectedAddress.value = addressList.value[0]
        }
      }
    }
  } catch (error) {
    console.error('加载地址失败:', error)
  }
}

// 加载可用优惠券
const loadCoupons = async () => {
  if (productAmount.value <= 0) return
  
  try {
    const productIds = checkoutItems.value.map(item => item.productId)
    const response = await getAvailableCoupons({
      product_amount: productAmount.value,
      product_ids: productIds
    })
    availableCoupons.value = response.data.data.user_coupons || []
  } catch (error) {
    console.error('加载优惠券失败:', error)
  }
}

// 选择优惠券
const chooseCoupon = (coupon: UserCoupon | null) => {
  selectedCoupon.value = coupon
}

// 监听商品金额变化
watch(productAmount, (newVal) => {
  if (newVal > 0) {
    loadCoupons()
  }
  // 如果已选优惠券不满足条件，清除选择
  if (selectedCoupon.value && selectedCoupon.value.coupon_snapshot) {
    const minAmount = selectedCoupon.value.coupon_snapshot.min_amount || 0
    if (newVal < minAmount) {
      selectedCoupon.value = null
    }
  }
}, { immediate: true })

// 提交订单
const submitOrder = async () => {
  if (!selectedAddress.value) {
    showToast('请选择收货地址')
    return
  }

  if (checkoutItems.value.length === 0) {
    showToast('请选择商品')
    return
  }

  try {
    await showConfirmDialog({
      title: '确认下单',
      message: `订单金额 ¥${totalAmount.value.toFixed(2)}，确认提交？`
    })
  } catch {
    return
  }

  submitting.value = true
  try {
    const cartItemIds = checkoutItems.value.map(item => item.id)

    const response = await orderApi.create({
      address_id: String(selectedAddress.value.id),
      cart_item_ids: cartItemIds,
      remark: remark.value,
      user_coupon_id: selectedCoupon.value?.id
    })

    if (response.data.success) {
      const orderNo = response.data.data.order_no
      cartStore.fetchCart()
      sessionStorage.removeItem('checkout_items')
      showToast('下单成功')
      router.replace({ name: 'order-detail', params: { orderNo } })
    } else {
      showToast(response.data.message || '下单失败')
    }
  } catch (error: any) {
    console.error('下单失败:', error)
    showToast(error.response?.data?.message || '下单失败，请重试')
  } finally {
    submitting.value = false
  }
}

onMounted(() => {
  const cartData = sessionStorage.getItem('checkout_items')

  if (cartData) {
    try {
      const parsed = JSON.parse(cartData)
      // 校验数据结构：必须是数组且每项至少包含有效 id 和 productId
      if (!Array.isArray(parsed) || !parsed.every((item: any) => item.id && item.productId)) {
        sessionStorage.removeItem('checkout_items')
        router.replace({ name: 'cart' })
        return
      }
      checkoutItems.value = parsed
    } catch {
      sessionStorage.removeItem('checkout_items')
      router.replace({ name: 'cart' })
      return
    }
  }

  if (checkoutItems.value.length === 0) {
    showToast('请选择商品')
    router.replace({ name: 'cart' })
    return
  }

  loadAddresses()
})
</script>

<style scoped lang="scss">
.checkout-page {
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
  /* 给底部操作栏留空间（含安全区域） */
  padding-bottom: calc(70px + constant(safe-area-inset-bottom));
  padding-bottom: calc(70px + env(safe-area-inset-bottom));
}

.address-section {
  display: flex;
  align-items: center;
  background-color: #fff;
  padding: 16px;
  margin-bottom: 8px;

  .address-info {
    flex: 1;

    .address-header {
      display: flex;
      align-items: center;
      gap: 8px;
      margin-bottom: 6px;

      .name {
        font-size: 16px;
        font-weight: 500;
      }

      .phone {
        font-size: 14px;
        color: var(--text-color-secondary);
      }
    }

    .address-detail {
      font-size: 14px;
      color: var(--text-color);
      line-height: 1.4;
    }
  }

  .no-address {
    flex: 1;
    display: flex;
    align-items: center;
    gap: 8px;
    color: var(--text-color-secondary);
    font-size: 14px;

    .van-icon {
      font-size: 16px;
    }
  }

  > .van-icon {
    font-size: 16px;
    color: var(--text-color-secondary);
  }
}

.goods-section {
  background-color: #fff;
  padding: 16px;
  margin-bottom: 8px;

  .section-title {
    font-size: 14px;
    font-weight: 500;
    margin-bottom: 12px;
  }
}

.goods-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.goods-item {
  display: flex;
  gap: 12px;

  .goods-image {
    width: 80px;
    height: 80px;
    border-radius: 4px;
    flex-shrink: 0;
  }

  .goods-info {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;

    .goods-name {
      font-size: 14px;
      line-height: 1.4;
    }

    .goods-sku {
      font-size: 12px;
      color: var(--text-color-secondary);
      margin-top: 4px;
    }

    .goods-bottom {
      margin-top: auto;
      display: flex;
      justify-content: space-between;
      align-items: center;

      .goods-price-wrapper {
        display: flex;
        align-items: center;
        gap: 4px;
      }

      .goods-price {
        font-size: 14px;
        color: var(--danger-color);
        font-weight: 500;
      }

      .goods-original-price {
        color: var(--text-color-secondary);
        font-size: 12px;
        text-decoration: line-through;
      }

      .goods-quantity {
        color: var(--text-color-secondary);
        font-size: 12px;
      }
    }
  }
}

.remark-section {
  background-color: #fff;
  margin-bottom: 8px;
}

.coupon-section {
  display: flex;
  align-items: center;
  background-color: #fff;
  padding: 16px;
  margin-bottom: 8px;

  .coupon-label {
    font-size: 14px;
    color: #333;
    margin-right: 16px;
  }

  .coupon-value {
    flex: 1;
    display: flex;
    align-items: center;
    gap: 8px;
    justify-content: flex-end;
  }

  .coupon-discount {
    color: #ee0a24;
    font-size: 14px;
    font-weight: 500;
  }

  .coupon-name {
    color: #666;
    font-size: 12px;
  }

  .coupon-available {
    color: #ee0a24;
    font-size: 14px;
  }

  .coupon-none {
    color: #999;
    font-size: 14px;
  }
  .van-icon {
    font-size: 16px;
    color: var(--text-color-secondary);
  }
}

.restricted-warning {
  display: flex;
  padding: 12px 16px;
  background-color: #fff7e6;
  margin-bottom: 8px;
  gap: 8px;

  .van-icon {
    color: #fa8c16;
    font-size: 18px;
    flex-shrink: 0;
    margin-top: 2px;
  }

  .warning-content {
    flex: 1;
  }

  .warning-title {
    font-size: 14px;
    color: #fa8c16;
    font-weight: 500;
    margin-bottom: 4px;
  }

  .warning-item {
    font-size: 13px;
    color: #666;
    padding-left: 8px;
    line-height: 1.5;
  }
}

.price-section {
  background-color: #fff;
  padding: 16px;

  .price-row {
    display: flex;
    justify-content: space-between;
    font-size: 14px;
    padding: 6px 0;

    &.discount {
      color: #ee0a24;
    }

    &.total {
      border-top: 1px solid var(--border-color);
      margin-top: 8px;
      padding-top: 12px;
      font-weight: 500;

      .total-price {
        color: var(--danger-color);
        font-size: 18px;
      }
    }
  }
}

.submit-bar {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 8px 16px;
  /* iOS 安全区域适配 */
  padding-bottom: calc(8px + constant(safe-area-inset-bottom));
  padding-bottom: calc(8px + env(safe-area-inset-bottom));
  background-color: #fff;
  border-top: 1px solid var(--border-color);

  .total-info {
    font-size: 14px;

    .total-amount {
      color: var(--danger-color);
      font-size: 18px;
      font-weight: 500;
    }
  }

  .van-button {
    min-width: 120px;
  }
}

.image-placeholder {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  background-color: #f5f5f5;

  .van-icon {
    font-size: 24px;
    color: #c8c9cc;
  }
}

.text-ellipsis-2 {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
</style>
