<template>
  <div class="venue-products-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 页面加载状态 -->
      <div v-if="pageLoading" class="page-loading">
        <van-loading type="spinner" />
      </div>

    <template v-else>
      <!-- 会场头部 -->
      <div v-if="venue" class="venue-header">
        <van-image
          v-if="venue.cover_images && venue.cover_images.length > 0"
          :src="venue.cover_images[0]"
          fit="cover"
          class="venue-cover"
        >
          <template #error>
            <div class="image-placeholder cover-placeholder">
              <van-icon name="photo-o" />
            </div>
          </template>
        </van-image>
        <div class="venue-info">
          <div class="venue-title">{{ venue.title || venue.name }}</div>
          <div v-if="venue.description" class="venue-desc">{{ venue.description }}</div>
          <!-- 折扣信息 -->
          <van-tag v-if="venue.discount" type="danger" size="medium" class="discount-tag">
            {{ venue.discount.description }}
          </van-tag>
        </div>
      </div>

      <!-- 商品列表 -->
      <div class="product-section">
        <van-list
          v-model:loading="loading"
          :finished="finished"
          :finished-text="products.length > 0 ? '没有更多了' : ''"
          @load="loadProducts"
        >
          <div class="product-grid">
            <div
              v-for="product in products"
              :key="product.id"
              class="product-card"
              @click="goProduct(product)"
            >
              <van-image :src="product.image" fit="cover" class="product-image">
                <template #error>
                  <div class="image-placeholder">
                    <van-icon name="photo-o" />
                  </div>
                </template>
              </van-image>
              <div class="product-info">
                <div class="product-name text-ellipsis-2">{{ product.name }}</div>
                <div class="product-title text-ellipsis" v-if="product.title">{{ product.title }}</div>
                <div class="product-price">
                  <span class="symbol">¥</span>
                  <span class="integer">{{ formatPrice(product.price).integer }}</span>
                  <span class="decimal">.{{ formatPrice(product.price).decimal }}</span>
                </div>
              </div>
            </div>
          </div>
        </van-list>

        <!-- 空状态 -->
        <van-empty v-if="!loading && finished && products.length === 0" description="暂无商品" />
      </div>
    </template>

    <!-- 无会场状态 -->
    <van-empty v-if="!pageLoading && !venue" description="会场不存在" />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import venueApi from '@/api/venue'

const router = useRouter()
const route = useRoute()

const pageLoading = ref(true)
const venue = ref<any>(null)
const products = ref<any[]>([])
const loading = ref(false)
const finished = ref(false)
const page = ref(1)

// 格式化价格
const formatPrice = (price: number) => {
  const fixed = price.toFixed(2)
  const [integer, decimal] = fixed.split('.')
  return { integer, decimal }
}

// 加载会场数据
const loadVenueData = async () => {
  try {
    const venueId = route.params.id as string
    const response = await venueApi.getDetail(venueId)
    if (response.data.success) {
      venue.value = response.data.data
    }
  } catch (error) {
    console.error('加载会场失败:', error)
  } finally {
    pageLoading.value = false
  }
}

// 加载商品
const loadProducts = async () => {
  if (finished.value) return

  try {
    const venueId = route.params.id as string
    const response = await venueApi.getProducts(venueId, page.value)
    
    if (response.data.success) {
      const newProducts = response.data.data.products || []
      products.value.push(...newProducts)
      
      if (newProducts.length < 20) {
        finished.value = true
      } else {
        page.value++
      }
    }
  } catch (error) {
    console.error('加载商品失败:', error)
    finished.value = true
  } finally {
    loading.value = false
  }
}

// 跳转商品详情
const goProduct = (product: any) => {
  const venueNo = route.params.id as string
  router.push({ 
    name: 'product-detail', 
    params: { id: product.id },
    query: { venue_no: venueNo }
  })
}

onMounted(() => {
  loadVenueData()
})
</script>

<style scoped lang="scss">
.venue-products-page {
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
}

.page-loading {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 200px;
}

.venue-header {
  position: relative;
  height: 160px;
  overflow: hidden;

  .venue-cover {
    width: 100%;
    height: 100%;
  }

  .venue-info {
    position: absolute;
    bottom: 0;
    left: 0;
    right: 0;
    padding: 16px;
    background: linear-gradient(transparent, rgba(0, 0, 0, 0.7));
    color: #fff;

    .venue-title {
      font-size: 20px;
      font-weight: 600;
      margin-bottom: 4px;
    }

    .venue-desc {
      font-size: 13px;
      opacity: 0.9;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    .discount-tag {
      margin-top: 8px;
    }
  }
}

.product-section {
  padding: 12px;
}

.product-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 12px;
}

.product-card {
  background-color: #fff;
  border-radius: 8px;
  overflow: hidden;

  .product-image {
    width: 100%;
    aspect-ratio: 1;
  }

  .product-info {
    padding: 8px 10px 12px;

    .product-name {
      font-size: 14px;
      color: var(--text-color);
      line-height: 1.4;
      margin-bottom: 4px;
      min-height: 40px;
    }

    .product-title {
      font-size: 12px;
      color: var(--text-color-secondary);
      margin-bottom: 6px;
    }

    .product-price {
      color: var(--danger-color);
      font-weight: 500;

      .symbol {
        font-size: 12px;
      }

      .integer {
        font-size: 18px;
      }

      .decimal {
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

  &.cover-placeholder {
    height: 160px;
  }
}

.text-ellipsis {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.text-ellipsis-2 {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
</style>
