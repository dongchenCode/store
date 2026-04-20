<template>
  <div class="product-card" @click="$emit('click')">
    <van-image :src="product.image" fit="cover" class="product-image">
      <template #error>
        <div class="image-placeholder">
          <van-icon name="photo-o" />
        </div>
      </template>
    </van-image>
    <div class="product-info">
      <div v-if="showTags && product.tags?.length" class="product-tags">
        {{ product.tags.slice(0, maxTags).join(' | ') }}
      </div>
      <div class="product-name text-ellipsis-2">{{ product.name }}</div>
      <div class="product-bottom">
        <div class="product-price">
          <span class="current-price">
            <span class="symbol">¥</span>
            <span class="integer">{{ priceFormat.integer }}</span>
            <span v-if="showDecimal" class="decimal">.{{ priceFormat.decimal }}</span>
          </span>
          <span v-if="showOriginalPrice" class="original-price">¥{{ product.original_price }}</span>
        </div>
        <div v-if="showCartBtn" class="add-cart-btn" @click.stop="$emit('add-cart')">
          <van-icon name="cart-o" />
        </div>
      </div>
      <!-- 分销佣金 -->
      <div v-if="product.commission" class="commission-info">
        <van-icon name="gold-coin-o" />
        <span>赚 ¥{{ product.commission.estimated.toFixed(2) }}</span>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import type { Product } from '@/types'
import { formatPrice, getProductDisplayPrice } from '@/utils/format'

interface Props {
  product: Product
  showTags?: boolean
  maxTags?: number
  showDecimal?: boolean
  showCartBtn?: boolean
}

const props = withDefaults(defineProps<Props>(), {
  showTags: true,
  maxTags: 2,
  showDecimal: true,
  showCartBtn: true,
})

defineEmits<{
  (e: 'click'): void
  (e: 'add-cart'): void
}>()

// 格式化价格
const priceFormat = computed(() => {
  const price = getProductDisplayPrice(props.product)
  return formatPrice(price)
})

// 是否显示原价
const showOriginalPrice = computed(() => {
  const displayPrice = getProductDisplayPrice(props.product)
  return props.product.original_price && props.product.original_price > displayPrice
})
</script>

<style scoped lang="scss">
.product-card {
  background-color: #fff;
  border-radius: 8px;
  overflow: hidden;
  
  .product-image {
    width: 100%;
    aspect-ratio: 1;
  }
  
  .product-info {
    padding: 0px 8px 10px 8px;
    
    .product-tags {
      font-size: 11px;
      color: #999;
      margin-bottom: 4px;
      line-height: 1.4;
    }
    
    .product-name {
      font-size: 13px;
      line-height: 1.4;
      // height: 2.8em;
      margin-bottom: 6px;
    }
    
    .product-bottom {
      display: flex;
      align-items: center;
      justify-content: space-between;
    }
    
    .product-price {
      display: flex;
      align-items: baseline;
      gap: 4px;
      
      .current-price {
        color: var(--danger-color);
        font-weight: 500;
        
        .symbol {
          font-size: 12px;
        }
        
        .integer {
          font-size: 16px;
        }
        
        .decimal {
          font-size: 12px;
        }
      }
      
      .original-price {
        font-size: 11px;
        color: #999;
        text-decoration: line-through;
      }
    }
    
    .add-cart-btn {
      width: 24px;
      height: 24px;
      border-radius: 50%;
      background: linear-gradient(135deg, #ff6034, #ee0a24);
      display: flex;
      align-items: center;
      justify-content: center;
      flex-shrink: 0;
      
      .van-icon {
        color: #fff;
        font-size: 14px;
      }
    }

    .commission-info {
      display: flex;
      align-items: center;
      gap: 2px;
      font-size: 11px;
      color: #ff9500;
      margin-top: 4px;
      
      .van-icon {
        font-size: 12px;
      }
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
    font-size: 32px;
    color: #c8c9cc;
  }
}
</style>
