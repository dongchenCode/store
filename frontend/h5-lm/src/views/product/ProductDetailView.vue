<template>
  <div class="product-detail-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 加载状态 -->
      <div v-if="loading" class="loading-section">
        <van-loading type="spinner" />
      </div>

    <template v-else-if="product">
      <!-- 商品图片轮播 -->
      <div class="swiper-section">
        <van-swipe :autoplay="0" lazy-render>
          <van-swipe-item v-for="(img, index) in product.images" :key="index">
            <van-image :src="img" fit="contain" class="product-image">
              <template #error>
                <div class="image-placeholder">
                  <van-icon name="photo-o" />
                </div>
              </template>
            </van-image>
          </van-swipe-item>
          <template v-if="!product.images || product.images.length === 0">
            <van-swipe-item>
              <div class="image-placeholder product-image">
                <van-icon name="photo-o" />
              </div>
            </van-swipe-item>
          </template>
          <template #indicator="{ active, total }">
            <div class="custom-indicator">{{ active + 1 }}/{{ total }}</div>
          </template>
        </van-swipe>
      </div>

      <!-- 商品信息 -->
      <div class="product-info-section">
        <!-- 促销标签 -->
        <div v-if="isOnPromotion" class="promotion-banner">
          <van-icon name="fire-o" />
          <span>限时促销</span>
          <span v-if="currentDiscountRate" class="discount-tag">{{ currentDiscountRate }}折</span>
        </div>
        
        <div class="product-price">
          <span class="symbol">¥</span>
          <span class="amount">{{ currentEffectivePrice }}</span>
          <span v-if="showOriginalPrice" class="original-price">¥{{ currentOriginalPrice }}</span>
          <van-tag v-if="isOnPromotion" type="danger" size="medium" class="promo-tag">{{ currentPromotionTag }}</van-tag>
        </div>
        <!-- 分销佣金提示 -->
        <div v-if="product.commission" class="commission-banner">
          <van-icon name="gold-coin-o" />
          <span>推广可赚 ¥{{ product.commission.estimated.toFixed(2) }}</span>
          <span class="commission-type">({{ product.commission.type === 'fixed' ? '固定佣金' : `${product.commission.value}%` }})</span>
        </div>
        <div class="product-name">{{ product.name }}</div>
        <div class="product-title">{{ product.title }}</div>
      </div>

      <!-- 规格选择 -->
      <div class="spec-section" @click="showSkuPopup = true">
        <van-cell title="选择" :value="selectedSkuText" is-link />
      </div>

      <!-- 商品描述 -->
      <div v-if="product.description" class="desc-section">
        <div class="section-title">商品详情</div>
        <div class="desc-content" v-html="sanitizedDescription"></div>
      </div>

      <!-- 底部操作栏 -->
      <van-action-bar>
        <van-action-bar-icon icon="chat-o" text="客服" @click="contactService" />
        <van-action-bar-icon icon="cart-o" text="购物车" :badge="cartCount || ''" @click="goCart" />
        <van-action-bar-button type="warning" text="加入购物车" @click="addToCart" />
        <van-action-bar-button type="danger" text="立即购买" @click="buyNow" />
      </van-action-bar>

      <!-- SKU 选择弹窗 -->
      <van-popup v-model:show="showSkuPopup" position="bottom" round safe-area-inset-bottom>
        <div class="sku-popup">
          <div class="sku-header">
            <van-image :src="selectedSku?.image || product.images?.[0]" fit="cover" class="sku-image">
              <template #error>
                <div class="image-placeholder sku-image">
                  <van-icon name="photo-o" />
                </div>
              </template>
            </van-image>
            <div class="sku-info">
              <div class="sku-price">
                <span class="symbol">¥</span>{{ selectedSkuEffectivePrice }}
                <span v-if="selectedSkuOnPromotion && selectedSku" class="sku-original-price">¥{{ selectedSku.price }}</span>
              </div>
              <div v-if="selectedSkuOnPromotion && selectedSkuDiscountRate" class="sku-discount">
                <van-tag type="danger" size="medium">{{ selectedSkuDiscountRate }}折</van-tag>
              </div>
              <div class="sku-stock">库存 {{ selectedSku?.stock || product.stock }} 件</div>
            </div>
            <van-icon name="cross" class="close-icon" @click="showSkuPopup = false" />
          </div>

          <!-- 规格选项 -->
          <div v-for="spec in product.spec_options" :key="spec.name" class="spec-group">
            <div class="spec-name">{{ spec.name }}</div>
            <div class="spec-values">
              <van-tag
                v-for="value in spec.values"
                :key="value"
                :type="getSpecTagType(spec.name, value)"
                :class="{ 'spec-disabled': isSpecDisabled(spec.name, value) }"
                size="large"
                @click="handleSpecClick(spec.name, value)"
              >
                {{ value }}
              </van-tag>
            </div>
          </div>

          <!-- 数量 -->
          <div class="quantity-section">
            <span class="quantity-label">数量</span>
            <van-stepper v-model="quantity" :min="1" :max="selectedSku?.stock || 99" />
          </div>

          <!-- 操作按钮 -->
          <div class="sku-actions">
            <van-button
              v-if="skuAction === 'cart'"
              block
              type="warning"
              :disabled="!selectedSku || selectedSku.stock <= 0"
              @click="confirmAddToCart"
            >
              {{ selectedSku && selectedSku.stock <= 0 ? '库存不足' : '加入购物车' }}
            </van-button>
            <van-button
              v-else
              block
              type="danger"
              :disabled="!selectedSku || selectedSku.stock <= 0"
              @click="confirmBuyNow"
            >
              {{ selectedSku && selectedSku.stock <= 0 ? '库存不足' : '立即购买' }}
            </van-button>
          </div>
        </div>
      </van-popup>
    </template>

    <!-- 商品不存在 -->
    <van-empty v-else description="商品不存在" />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import DOMPurify from 'dompurify'
import productApi from '@/api/product'
import cartApi from '@/api/cart'
import { contactCustomerService } from '@/api/customerService'
import { useCartStore } from '@/stores/cart'
import { useAuthStore } from '@/stores/auth'

const route = useRoute()
const router = useRouter()
const cartStore = useCartStore()
const authStore = useAuthStore()

const productId = computed(() => route.params.id as string)

const loading = ref(true)
const product = ref<any>(null)
const showSkuPopup = ref(false)
const skuAction = ref<'cart' | 'buy'>('cart')
const quantity = ref(1)
const selectedSpecs = ref<Record<string, string>>({})

const cartCount = computed(() => cartStore.totalCount)

// 当前选中的 SKU
const selectedSku = computed(() => {
  if (!product.value?.skus || !product.value.spec_options) return null
  
  const specCount = product.value.spec_options.length
  const selectedCount = Object.keys(selectedSpecs.value).length
  
  if (selectedCount !== specCount) return null
  
  return product.value.skus.find((sku: any) => {
    return product.value.spec_options.every((spec: any) => {
      const selectedValue = selectedSpecs.value[spec.name]
      const skuValue = sku.specs?.[spec.name]
      return selectedValue === skuValue
    })
  })
})

// 安全处理商品描述 HTML
const sanitizedDescription = computed(() => {
  if (!product.value?.description) return ''
  return DOMPurify.sanitize(product.value.description, {
    ALLOWED_TAGS: ['p', 'br', 'strong', 'em', 'u', 's', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 
                   'ul', 'ol', 'li', 'blockquote', 'a', 'img', 'table', 'thead', 'tbody', 
                   'tr', 'th', 'td', 'div', 'span', 'pre', 'code'],
    ALLOWED_ATTR: ['href', 'src', 'alt', 'title', 'class', 'style', 'target', 'width', 'height'],
    ALLOW_DATA_ATTR: false
  })
})

// 是否有促销
const isOnPromotion = computed(() => {
  if (selectedSku.value) {
    return selectedSku.value.on_promotion
  }
  return product.value?.on_promotion
})

// 当前促销标签
const currentPromotionTag = computed(() => {
  if (selectedSku.value) {
    return selectedSku.value.promotion_tag || '促销'
  }
  return product.value?.promotion_tag || '促销'
})

// 当前有效价格（考虑促销）
const currentEffectivePrice = computed(() => {
  if (selectedSku.value) {
    return selectedSku.value.effective_price || selectedSku.value.price
  }
  return product.value?.min_effective_price || product.value?.price || 0
})

// 当前原价（用于划线）
const currentOriginalPrice = computed(() => {
  if (selectedSku.value) {
    // 如果在促销中，原价显示 sku 的原始售价
    if (selectedSku.value.on_promotion) {
      return selectedSku.value.price
    }
    // 否则显示原价字段
    return selectedSku.value.original_price
  }
  return product.value?.price || product.value?.original_price
})

// 是否显示原价
const showOriginalPrice = computed(() => {
  if (isOnPromotion.value) return true
  return product.value?.original_price && product.value.original_price > product.value.price
})

// 当前折扣率
const currentDiscountRate = computed(() => {
  if (selectedSku.value?.on_promotion) {
    return selectedSku.value.discount_rate
  }
  // 如果商品有促销，计算最低促销价的折扣
  if (product.value?.on_promotion && product.value.min_promotion_price && product.value.price) {
    return ((product.value.min_promotion_price / product.value.price) * 10).toFixed(1)
  }
  return null
})

// 选中 SKU 的有效价格
const selectedSkuEffectivePrice = computed(() => {
  if (!selectedSku.value) return product.value?.min_effective_price || product.value?.price || 0
  return selectedSku.value.effective_price || selectedSku.value.price
})

// 选中 SKU 是否在促销
const selectedSkuOnPromotion = computed(() => {
  return selectedSku.value?.on_promotion || false
})

// 选中 SKU 的折扣率
const selectedSkuDiscountRate = computed(() => {
  return selectedSku.value?.discount_rate
})

// 当前价格（保留向后兼容）
const currentPrice = computed(() => {
  return currentEffectivePrice.value
})

// 选中的规格文本
const selectedSkuText = computed(() => {
  if (!product.value?.spec_options?.length) return '请选择'
  
  const values = Object.values(selectedSpecs.value)
  if (values.length === 0) return '请选择规格'
  
  return values.join(' / ')
})

// 判断规格是否选中
const isSpecSelected = (specName: string, value: string) => {
  return selectedSpecs.value[specName] === value
}

// 判断规格是否禁用（库存为0）
const isSpecDisabled = (specName: string, value: string) => {
  if (!product.value?.skus) return false
  
  // 创建一个临时的选中状态，将当前规格设为要检查的值
  const tempSpecs: Record<string, string> = { ...selectedSpecs.value, [specName]: value }
  
  // 查找所有匹配的 SKU
  const matchingSkus = product.value.skus.filter((sku: any) => {
    return Object.entries(tempSpecs).every(([name, val]) => {
      return sku.specs?.[name] === val
    })
  })
  
  // 如果没有匹配的 SKU，或者所有匹配的 SKU 库存都为 0，则禁用
  if (matchingSkus.length === 0) return false
  return matchingSkus.every((sku: any) => (sku.stock || 0) <= 0)
}

// 获取规格标签类型
const getSpecTagType = (specName: string, value: string) => {
  if (isSpecSelected(specName, value)) return 'primary'
  return 'default'
}

// 处理规格点击
const handleSpecClick = (specName: string, value: string) => {
  if (isSpecDisabled(specName, value)) return
  selectSpec(specName, value)
}

// 选择规格
const selectSpec = (specName: string, value: string) => {
  if (selectedSpecs.value[specName] === value) {
    delete selectedSpecs.value[specName]
  } else {
    selectedSpecs.value[specName] = value
  }
}

// 获取当前 SKU 或 fallback（无 SKU 商品使用商品级信息）
const getSkuOrFallback = () => {
  return selectedSku.value || {
    id: '',
    price: product.value.price,
    stock: product.value.stock,
    effective_price: product.value.min_effective_price,
    on_promotion: product.value.on_promotion,
    promotion_tag: product.value.promotion_tag,
    specs: {} as Record<string, string>,
    image: null as string | null
  }
}

// 加入购物车
const addToCart = () => {
  if (product.value?.skus?.length) {
    skuAction.value = 'cart'
    showSkuPopup.value = true
  } else {
    confirmAddToCart()
  }
}

// 确认加入购物车
const confirmAddToCart = async () => {
  // 检查登录状态
  if (!authStore.isLoggedIn) {
    router.push({ name: 'login', query: { redirect: route.fullPath } })
    return
  }

  const sku = getSkuOrFallback()
  
  const success = await cartStore.addItem({
    productId: productId.value,
    skuId: sku.id || '',
    quantity: quantity.value,
    venueNo: route.query.venue_no as string | undefined
  })
  
  if (success) {
    showSkuPopup.value = false
    showToast('已加入购物车')
  }
}

// 立即购买
const buyNow = () => {
  if (!authStore.isLoggedIn) {
    router.push({ name: 'login', query: { redirect: route.fullPath } })
    return
  }
  
  if (product.value?.skus?.length) {
    skuAction.value = 'buy'
    showSkuPopup.value = true
  } else {
    confirmBuyNow()
  }
}

// 确认立即购买
const confirmBuyNow = async () => {
  // 检查登录状态
  if (!authStore.isLoggedIn) {
    router.push({ name: 'login', query: { redirect: route.fullPath } })
    return
  }

  const sku = getSkuOrFallback()
  const skuId = sku.id || ''
  
  try {
    // 以 buy_now 来源写入购物车，不影响购物车列表展示
    const { data } = await cartApi.addItem({
      product_id: productId.value,
      sku_id: skuId,
      quantity: quantity.value,
      venue_no: route.query.venue_no as string | undefined,
      source: 'buy_now'
    })
    
    if (!data.success) {
      showToast(data.message || '操作失败')
      return
    }
    
    showSkuPopup.value = false
    
    // 构造结算商品数据
    const buyNowItem = {
      id: data.data.id,
      productId: productId.value,
      skuId,
      name: product.value.name || '',
      title: product.value.title || '',
      image: sku.image || product.value.images?.[0] || '',
      skuName: sku.specs ? Object.values(sku.specs).join(' / ') : '',
      price: sku.price || 0,
      effectivePrice: sku.effective_price || sku.price || 0,
      onPromotion: sku.on_promotion || false,
      promotionTag: sku.promotion_tag || '',
      quantity: quantity.value,
      stock: sku.stock || 0,
      venueNo: (route.query.venue_no as string) || undefined,
      shippingRule: product.value.shipping_rule || {},
      valid: true
    }
    
    sessionStorage.setItem('checkout_items', JSON.stringify([buyNowItem]))
    router.push({ name: 'checkout' })
  } catch (error: any) {
    showToast(error.response?.data?.message || '操作失败，请重试')
  }
}

// 去购物车
const goCart = () => {
  router.replace({ name: 'cart' })
}

// 联系客服
const contactService = () => {
  contactCustomerService()
}

// 加载商品详情
const loadProduct = async () => {
  loading.value = true
  try {
    const response = await productApi.getDetail(productId.value)
    if (response.data.success) {
      product.value = response.data.data.product
      // 默认选中第一个有库存的 SKU
      selectDefaultSku()
    }
  } catch (error) {
    console.error('加载商品详情失败:', error)
  } finally {
    loading.value = false
  }
}

// 默认选中 SKU：优先 is_default，其次有库存，最后第一个
const selectDefaultSku = () => {
  if (!product.value?.skus?.length || !product.value?.spec_options?.length) return
  
  const skus = product.value.skus
  // 优先选择：1. is_default=true 的 SKU，2. 有库存的第一个 SKU，3. 第一个 SKU
  const availableSku = skus.find((sku: any) => sku.is_default === true)
    || skus.find((sku: any) => sku.stock > 0)
    || skus[0]
  
  if (availableSku?.specs) {
    // 设置选中的规格
    selectedSpecs.value = { ...availableSku.specs }
  }
}

onMounted(() => {
  loadProduct()
})
</script>

<style scoped lang="scss">
.product-detail-page {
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
  padding-bottom: calc(60px + constant(safe-area-inset-bottom));
  padding-bottom: calc(60px + env(safe-area-inset-bottom));
}

.loading-section {
  display: flex;
  justify-content: center;
  align-items: center;
  height: 300px;
}

.swiper-section {
  .product-image {
    width: 100%;
    height: 375px;
    background-color: #f5f5f5;
  }
  
  .custom-indicator {
    position: absolute;
    right: 12px;
    bottom: 12px;
    padding: 4px 10px;
    font-size: 12px;
    background: rgba(0, 0, 0, 0.5);
    border-radius: 12px;
    color: #fff;
  }
}

.product-info-section {
  background-color: #fff;
  padding: 12px;
  
  .promotion-banner {
    display: flex;
    align-items: center;
    gap: 4px;
    padding: 8px 12px;
    margin: -12px -12px 12px -12px;
    background: linear-gradient(90deg, #ff6034 0%, #ee0a24 100%);
    color: #fff;
    font-size: 13px;
    font-weight: 500;
    
    .van-icon {
      font-size: 16px;
    }
    
    .discount-tag {
      margin-left: auto;
      padding: 2px 8px;
      background: rgba(255, 255, 255, 0.2);
      border-radius: 10px;
      font-size: 12px;
    }
  }

  .commission-banner {
    display: flex;
    align-items: center;
    gap: 4px;
    padding: 6px 10px;
    margin-bottom: 8px;
    background: linear-gradient(90deg, #fff7e6 0%, #fff2d9 100%);
    border-radius: 6px;
    color: #ff9500;
    font-size: 13px;
    font-weight: 500;
    
    .van-icon {
      font-size: 16px;
    }
    
    .commission-type {
      font-size: 11px;
      font-weight: normal;
      opacity: 0.8;
    }
  }
  
  .product-price {
    color: var(--danger-color);
    margin-bottom: 8px;
    display: flex;
    align-items: baseline;
    
    .symbol {
      font-size: 14px;
    }
    
    .amount {
      font-size: 24px;
      font-weight: 500;
    }
    
    .original-price {
      font-size: 12px;
      color: var(--text-color-secondary);
      text-decoration: line-through;
      margin-left: 8px;
    }
    
    .promo-tag {
      margin-left: 8px;
      align-self: center;
    }
  }
  
  .product-name {
    font-size: 16px;
    font-weight: 500;
    line-height: 1.4;
    margin-bottom: 4px;
  }
  
  .product-title {
    font-size: 13px;
    color: var(--text-color-secondary);
  }
}

.spec-section {
  margin-top: 8px;
}

.desc-section {
  margin-top: 8px;
  background-color: #fff;
  
  .section-title {
    font-size: 14px;
    font-weight: 500;
    padding: 12px 12px 0;
    margin-bottom: 12px;
  }
  
  .desc-content {
    font-size: 14px;
    line-height: 1.6;
    
    :deep(img) {
      display: block;
      max-width: 100%;
      height: auto;
    }

    :deep(p) {
      margin: 0;
    }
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
    font-size: 48px;
    color: #c8c9cc;
  }
}

/* SKU 弹窗 */
.sku-popup {
  padding: 16px;
  max-height: 80vh;
  overflow-y: auto;
}

.sku-header {
  display: flex;
  padding-bottom: 16px;
  border-bottom: 1px solid var(--border-color);
  position: relative;
  
  .sku-image {
    width: 80px;
    height: 80px;
    border-radius: 4px;
    margin-right: 12px;
  }
  
  .sku-info {
    flex: 1;
    
    .sku-price {
      color: var(--danger-color);
      font-size: 20px;
      font-weight: 500;
      display: flex;
      align-items: baseline;
      
      .symbol {
        font-size: 14px;
      }
      
      .sku-original-price {
        font-size: 12px;
        color: var(--text-color-secondary);
        text-decoration: line-through;
        margin-left: 8px;
        font-weight: normal;
      }
    }
    
    .sku-discount {
      margin-top: 4px;
    }
    
    .sku-stock {
      font-size: 12px;
      color: var(--text-color-secondary);
      margin-top: 4px;
    }
  }
  
  .close-icon {
    position: absolute;
    right: 0;
    top: 0;
    font-size: 20px;
    color: var(--text-color-secondary);
  }
}

.spec-group {
  padding: 16px 0;
  border-bottom: 1px solid var(--border-color);
  
  .spec-name {
    font-size: 14px;
    margin-bottom: 12px;
  }
  
  .spec-values {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
    
    .spec-disabled {
      opacity: 0.4;
      cursor: not-allowed;
      text-decoration: line-through;
      background-color: #f5f5f5 !important;
      border-color: #dcdee0 !important;
      color: #c8c9cc !important;
    }
  }
}

.quantity-section {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 16px 0;
  
  .quantity-label {
    font-size: 14px;
  }
}

.sku-actions {
  padding-top: 16px;
}
</style>
