<template>
  <div class="cart-page">
    <!-- 未登录提示 -->
    <template v-if="!authStore.isLoggedIn">
      <van-empty description="请先登录后查看购物车">
        <van-button round type="primary" @click="goLogin">去登录</van-button>
      </van-empty>
    </template>

    <!-- 已登录 -->
    <template v-else>
      <!-- 加载中 -->
      <div v-if="cartStore.loading && !cartStore.loaded" class="loading-container">
        <van-loading size="24px">加载中...</van-loading>
      </div>

      <!-- 可滚动内容区域 -->
      <div v-else class="scroll-content">
        <!-- 购物车列表 -->
        <div v-if="cartItems.length > 0" class="cart-list">
        <van-checkbox-group v-model="checkedItems">
          <van-swipe-cell v-for="item in cartItems" :key="item.id">
            <div class="cart-item" :class="{ 'cart-item--invalid': !item.valid }">
              <van-checkbox :name="item.id" class="item-checkbox" :disabled="!item.valid" />
              <van-image :src="item.image" fit="cover" class="item-image" @click="goProduct(item)">
                <template #error>
                  <div class="image-placeholder">
                    <van-icon name="photo-o" />
                  </div>
                </template>
              </van-image>
              <div class="item-info">
                <div class="item-name text-ellipsis" @click="goProduct(item)">{{ item.name || '商品已失效' }}</div>
                <div class="item-sku-row">
                  <span v-if="item.skuName" class="item-sku">{{ item.skuName }}</span>
                  <van-tag v-if="item.onPromotion && item.valid" type="danger" size="medium" class="promo-tag">{{ item.promotionTag || '促销' }}</van-tag>
                </div>
                <div v-if="!item.valid" class="item-invalid-tip">商品已失效</div>
                <div v-else class="item-bottom">
                  <div class="item-price">
                    <span class="current-price"><span class="symbol">¥</span>{{ item.effectivePrice }}</span>
                    <span v-if="item.onPromotion && item.price" class="original-price">¥{{ item.price }}</span>
                  </div>
                  <van-stepper
                    v-model="item.quantity"
                    :min="1"
                    :max="item.stock"
                    theme="round"
                    button-size="22"
                    @change="updateQuantity(item)"
                  />
                </div>
              </div>
            </div>
            <template #right>
              <van-button
                square
                type="danger"
                text="删除"
                class="delete-btn"
                @click="removeItem(item)"
              />
            </template>
          </van-swipe-cell>
        </van-checkbox-group>
        </div>

        <!-- 空购物车 -->
        <van-empty v-else description="购物车是空的" image="https://fastly.jsdelivr.net/npm/@vant/assets/custom-empty-image.png">
          <van-button round type="primary" @click="goHome">去逛逛</van-button>
        </van-empty>
      </div>

      <!-- 底部结算栏 -->
	  <van-submit-bar
		v-if="cartItems.length > 0"
		:price="totalPrice * 100"
		button-text="去结算"
		:disabled="checkedItems.length === 0"
		:safe-area-inset-bottom="false"
		@submit="goCheckout"
		class="submit-bar"
	  >
		<van-checkbox v-model="allChecked" @change="toggleAll">全选</van-checkbox>
	  </van-submit-bar>
    </template>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import { useCartStore, type CartItem } from '@/stores/cart'
import { useAuthStore } from '@/stores/auth'

const router = useRouter()
const cartStore = useCartStore()
const authStore = useAuthStore()

const checkedItems = ref<number[]>([])

const cartItems = computed(() => cartStore.currentMerchantItems)

// 计算选中商品总价（使用 effectivePrice）
const totalPrice = computed(() => {
  return cartItems.value
    .filter(item => checkedItems.value.includes(item.id) && item.valid)
    .reduce((sum, item) => sum + item.effectivePrice * item.quantity, 0)
})

// 全选状态（只选有效商品）
const validItems = computed(() => cartItems.value.filter(item => item.valid))

const allChecked = computed({
  get: () => checkedItems.value.length === validItems.value.length && validItems.value.length > 0,
  set: (val: boolean) => {
    if (val) {
      checkedItems.value = validItems.value.map(item => item.id)
    } else {
      checkedItems.value = []
    }
  }
})

// 全选切换
const toggleAll = (checked: boolean) => {
  allChecked.value = checked
}

// 更新数量
const updateQuantity = async (item: CartItem) => {
  await cartStore.updateQuantity(item.id, item.quantity)
}

// 删除商品
const removeItem = async (item: CartItem) => {
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: '确定要删除该商品吗？',
    })
    const success = await cartStore.removeItem(item.id)
    if (success) {
      checkedItems.value = checkedItems.value.filter(id => id !== item.id)
      showToast('已删除')
    }
  } catch {
    // 取消
  }
}

// 跳转商品详情
const goProduct = (item: CartItem) => {
  router.push({ name: 'product-detail', params: { id: item.productId } })
}

// 去首页
const goHome = () => {
  router.push({ name: 'home' })
}

// 去登录
const goLogin = () => {
  router.push({ name: 'login', query: { redirect: '/cart' } })
}

// 去结算
const goCheckout = () => {
  if (checkedItems.value.length === 0) {
    showToast('请选择商品')
    return
  }
  
  // 保存选中的商品到 sessionStorage
  const selectedItems = cartItems.value.filter(item => checkedItems.value.includes(item.id) && item.valid)
  sessionStorage.setItem('checkout_items', JSON.stringify(selectedItems))
  router.push({ name: 'checkout' })
}

// 监听购物车变化，移除已不存在的选中项
watch(cartItems, (items) => {
  const ids = items.map(item => item.id)
  checkedItems.value = checkedItems.value.filter(id => ids.includes(id))
}, { deep: true })

// 加载购物车
onMounted(() => {
  if (authStore.isLoggedIn && !cartStore.loaded) {
    cartStore.fetchCart()
  }
})
</script>

<style scoped lang="scss">
.cart-page {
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
  // 为底部结算栏留空间
  padding-bottom: 50px;
}

.submit-bar {
  position: fixed;
  bottom: calc(50px + env(safe-area-inset-bottom));
  width: 100%;
  z-index: 100;
}

.cart-list {
  padding: 12px;
}

.cart-item {
  display: flex;
  align-items: flex-start;
  background-color: #fff;
  padding: 12px;
  border-radius: 8px;
  margin-bottom: 8px;
  
  .item-checkbox {
    margin-right: 8px;
    margin-top: 24px;
  }
  
  .item-image {
    width: 80px;
    height: 80px;
    border-radius: 4px;
    flex-shrink: 0;
    margin-right: 12px;
  }
  
  .item-info {
    flex: 1;
    min-width: 0;
    
    .item-name {
      font-size: 14px;
      line-height: 1.4;
      margin-bottom: 4px;
    }
    
    .item-sku-row {
      display: flex;
      align-items: center;
      gap: 6px;
      margin-bottom: 8px;
      
      .item-sku {
        font-size: 12px;
        color: var(--text-color-secondary);
      }
      
      .promo-tag {
        flex-shrink: 0;
      }
    }
    
    .item-bottom {
      display: flex;
      justify-content: space-between;
      align-items: center;
      
      .item-price {
        display: flex;
        align-items: center;
        gap: 4px;
        
        .current-price {
          color: var(--danger-color);
          font-size: 16px;
          font-weight: 500;
          
          .symbol {
            font-size: 12px;
          }
        }
        
        .original-price {
          color: var(--text-color-secondary);
          font-size: 12px;
          text-decoration: line-through;
        }
      }
    }
  }
}

.cart-item--invalid {
  opacity: 0.6;
  
  .item-image {
    filter: grayscale(100%);
  }
}

.item-invalid-tip {
  color: var(--danger-color);
  font-size: 12px;
  margin-top: 8px;
}

.loading-container {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
}

.delete-btn {
  height: 100%;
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
