<template>
  <van-popup v-model:show="visible" position="bottom" round safe-area-inset-bottom @update:show="$emit('update:show', $event)">
    <div class="sku-popup">
      <!-- 加载中 -->
      <div v-if="loading" class="loading-section">
        <van-loading type="spinner" />
      </div>

      <template v-else-if="product">
        <div class="sku-header">
          <van-image :src="currentImage" fit="cover" class="sku-image">
            <template #error>
              <div class="image-placeholder sku-image">
                <van-icon name="photo-o" />
              </div>
            </template>
          </van-image>
          <div class="sku-info">
            <div class="sku-price">
              <span class="symbol">¥</span>{{ currentEffectivePrice }}
              <span v-if="currentOnPromotion" class="sku-original-price">¥{{ currentOriginalPrice }}</span>
            </div>
            <div v-if="currentOnPromotion && currentDiscountRate" class="sku-discount">
              <van-tag type="danger" size="medium">{{ currentDiscountRate }}折</van-tag>
            </div>
            <div class="sku-stock">库存 {{ currentStock }} 件</div>
            <div v-if="selectedSkuText" class="sku-selected">已选：{{ selectedSkuText }}</div>
          </div>
          <van-icon name="cross" class="close-icon" @click="close" />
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
          <van-stepper v-model="quantity" :min="1" :max="currentStock || 99" :disabled="currentStock <= 0" />
        </div>

        <!-- 操作按钮 -->
        <div class="sku-actions">
          <van-button
            block
            type="warning"
            :disabled="!selectedSku || currentStock <= 0"
            @click="confirmAddToCart"
          >
            {{ selectedSku && currentStock <= 0 ? '库存不足' : '加入购物车' }}
          </van-button>
        </div>
      </template>

      <!-- 加载失败 -->
      <van-empty v-else description="商品信息加载失败" />
    </div>
  </van-popup>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { showToast } from 'vant'
import { useRouter } from 'vue-router'
import productApi from '@/api/product'
import { useCartStore } from '@/stores/cart'
import { useAuthStore } from '@/stores/auth'
import type { Product } from '@/types'

const props = defineProps<{
  show: boolean
  productId: string
  venueNo?: string
}>()

const emit = defineEmits<{
  (e: 'update:show', value: boolean): void
  (e: 'added'): void
}>()

const router = useRouter()
const cartStore = useCartStore()
const authStore = useAuthStore()

const visible = computed({
  get: () => props.show,
  set: (val) => emit('update:show', val)
})

const loading = ref(false)
const product = ref<Product | null>(null)
const quantity = ref(1)
const selectedSpecs = ref<Record<string, string>>({})

// 当前选中的 SKU
const selectedSku = computed(() => {
  if (!product.value?.skus || !product.value.spec_options) return null
  
  const specCount = product.value.spec_options.length
  const selectedCount = Object.keys(selectedSpecs.value).length
  
  if (selectedCount !== specCount) return null
  
  const specOptions = product.value.spec_options
  return product.value.skus.find((sku) => {
    return specOptions.every((spec) => {
      const selectedValue = selectedSpecs.value[spec.name]
      const skuValue = sku.specs?.[spec.name]
      return selectedValue === skuValue
    })
  }) || null
})

// 当前有效价格（促销价或正常价）
const currentEffectivePrice = computed(() => {
  if (selectedSku.value) {
    return selectedSku.value.effective_price || selectedSku.value.price || 0
  }
  return product.value?.min_effective_price || product.value?.price || 0
})

// 当前原价
const currentOriginalPrice = computed(() => {
  return selectedSku.value?.price || product.value?.price || 0
})

// 当前是否促销中
const currentOnPromotion = computed(() => {
  return selectedSku.value?.on_promotion || product.value?.on_promotion || false
})

// 当前折扣率
const currentDiscountRate = computed(() => {
  return selectedSku.value?.discount_rate || product.value?.discount_rate
})

// 当前价格（保留向后兼容）
const currentPrice = computed(() => {
  return currentEffectivePrice.value
})

// 当前库存
const currentStock = computed(() => {
  return selectedSku.value?.stock || product.value?.stock || 0
})

// 当前图片
const currentImage = computed(() => {
  return selectedSku.value?.image || product.value?.images?.[0] || ''
})

// 选中的规格文本
const selectedSkuText = computed(() => {
  const values = Object.values(selectedSpecs.value)
  if (values.length === 0) return ''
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
    // 检查这个 SKU 是否与所有已选规格匹配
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
  if (isSpecDisabled(specName, value)) return 'default'
  return 'default'
}

// 处理规格点击
const handleSpecClick = (specName: string, value: string) => {
  // 如果禁用则不响应点击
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

// 确认加入购物车
const confirmAddToCart = async () => {
  // 检查登录状态
  if (!authStore.isLoggedIn) {
    close()
    router.push({ name: 'login', query: { redirect: window.location.pathname } })
    return
  }

  if (!selectedSku.value || !product.value) {
    showToast('请选择完整规格')
    return
  }

  const sku = selectedSku.value

  const success = await cartStore.addItem({
    productId: props.productId,
    skuId: sku.id || '',
    quantity: quantity.value,
    venueNo: props.venueNo
  })
  
  if (success) {
    close()
    showToast('已加入购物车')
    emit('added')
  }
}

// 关闭弹窗
const close = () => {
  emit('update:show', false)
}

// 选中默认 SKU
const selectDefaultSku = () => {
  if (!product.value?.skus?.length) return

  const skus = product.value.skus
  // 优先选择：1. is_default=true 的 SKU，2. 有库存的第一个 SKU，3. 第一个 SKU
  const defaultSku = skus.find((s: any) => s.is_default === true)
    || skus.find((s: any) => (s.stock || 0) > 0)
    || skus[0]

  if (defaultSku?.specs) {
    selectedSpecs.value = { ...defaultSku.specs }
  }
}

// 加载商品详情
const loadProduct = async () => {
  if (!props.productId) return
  
  loading.value = true
  product.value = null
  selectedSpecs.value = {}
  quantity.value = 1
  
  try {
    const response = await productApi.getDetail(props.productId)
    if (response.data.success) {
      product.value = response.data.data.product
      // 自动选中默认 SKU
      selectDefaultSku()
    }
  } catch (error) {
    console.error('加载商品详情失败:', error)
  } finally {
    loading.value = false
  }
}

// 监听弹窗显示状态
watch(() => props.show, (newVal) => {
  if (newVal && props.productId) {
    loadProduct()
  }
})
</script>

<style scoped lang="scss">
.sku-popup {
  padding: 16px;
  max-height: 70vh;
  min-height: 200px;
  overflow-y: auto;
}

.loading-section {
  display: flex;
  justify-content: center;
  align-items: center;
  height: 150px;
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
    flex-shrink: 0;
  }
  
  .sku-info {
    flex: 1;
    min-width: 0;
    padding-right: 24px;
    
    .sku-price {
      color: var(--danger-color);
      font-size: 20px;
      font-weight: 500;
      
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
    
    .sku-selected {
      font-size: 12px;
      color: var(--text-color);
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

.image-placeholder {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  background-color: #f5f5f5;
  
  .van-icon {
    font-size: 32px;
    color: #c8c9cc;
  }
}
</style>
