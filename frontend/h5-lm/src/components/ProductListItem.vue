<template>
  <div class="product-list-item" @click="$emit('click')">
    <div class="image-wrapper">
      <van-image :src="product.image" fit="cover" class="product-image">
        <template #error>
          <div class="image-placeholder">
            <van-icon name="photo-o" />
          </div>
        </template>
      </van-image>
      <van-tag v-if="product.on_promotion" type="danger" size="medium" class="promo-badge">{{ product.promotion_tag || '促销' }}</van-tag>
    </div>
    <div class="product-info">
      <div v-if="showTags && product.tags?.length" class="product-tags">
        {{ product.tags.slice(0, maxTags).join(' | ') }}
      </div>
      <div class="product-name text-ellipsis-2">{{ product.name }}</div>
      <div v-if="product.title" class="product-title text-ellipsis">{{ product.title }}</div>
      <div class="product-bottom">
        <div class="product-price">
          <span class="current-price"><span class="symbol">¥</span>{{ displayPrice }}</span>
          <span v-if="showOriginalPrice" class="original-price">¥{{ originalPrice }}</span>
          <!-- 分销佣金 -->
          <span v-if="product.commission" class="commission-info">
            <van-icon name="gold-coin-o" />赚¥{{ product.commission.estimated.toFixed(2) }}
          </span>
        </div>
        <div v-if="showCartBtn" class="add-cart-btn" @click.stop="$emit('add-cart')">
          <van-icon name="cart-o" />
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import type { Product } from '@/types'
import { getProductDisplayPrice, getProductOriginalPrice } from '@/utils/format'

interface Props {
  product: Product
  showTags?: boolean
  maxTags?: number
  showCartBtn?: boolean
}

const props = withDefaults(defineProps<Props>(), {
  showTags: true,
  maxTags: 3,
  showCartBtn: true,
})

defineEmits<{
  (e: 'click'): void
  (e: 'add-cart'): void
}>()

// 显示价格
const displayPrice = computed(() => getProductDisplayPrice(props.product))

// 原价
const originalPrice = computed(() => getProductOriginalPrice(props.product))

// 是否显示原价
const showOriginalPrice = computed(() => {
  if (!originalPrice.value) return false
  return originalPrice.value > displayPrice.value
})
</script>

<style scoped lang="scss">
.product-list-item {
  display: flex;
  background-color: #fff;
  border-radius: 8px;
  overflow: hidden;
  padding: 12px;
  
  .image-wrapper {
    position: relative;
    flex-shrink: 0;
    margin-right: 12px;
    
    .promo-badge {
      position: absolute;
      top: 0;
      left: 0;
      border-radius: 4px 0 4px 0;
    }
  }
  
  .product-image {
    width: 100px;
    height: 100px;
    border-radius: 4px;
  }
  
  .product-info {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    position: relative;
    
    .product-tags {
      font-size: 11px;
      line-height: 1.4;
      color: #999;
      margin-bottom: 4px;
    }
    
    .product-name {
      font-size: 14px;
      line-height: 1.4;
      margin-bottom: 4px;
      padding-right: 36px;
    }
    
    .product-title {
      font-size: 12px;
      color: var(--text-color-secondary);
      margin-bottom: auto;
    }
    
    .product-bottom {
      display: flex;
      align-items: center;
      justify-content: space-between;
      margin-top: 8px;
    }
    
    .product-price {
      display: flex;
      align-items: baseline;
      gap: 6px;
      
      .current-price {
        color: var(--danger-color);
        font-size: 16px;
        font-weight: 500;
        
        .symbol {
          font-size: 12px;
        }
      }
      
      .original-price {
        font-size: 12px;
        color: #999;
        text-decoration: line-through;
      }
    }
    
    .add-cart-btn {
      width: 28px;
      height: 28px;
      border-radius: 50%;
      background: linear-gradient(135deg, #ff6034, #ee0a24);
      display: flex;
      align-items: center;
      justify-content: center;
      
      .van-icon {
        color: #fff;
        font-size: 16px;
      }
    }
    
    .commission-info {
      display: inline-flex;
      align-items: center;
      gap: 2px;
      margin-left: 6px;
      padding: 1px 6px;
      background: linear-gradient(135deg, #fff7e6, #ffeccc);
      border-radius: 4px;
      font-size: 11px;
      color: #ff8800;
      
      .van-icon {
        font-size: 11px;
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
    font-size: 24px;
    color: #c8c9cc;
  }
}
</style>
