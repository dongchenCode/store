<template>
  <div class="home-page">
    <!-- 搜索栏 -->
    <div class="search-bar">
      <van-search
        v-model="searchValue"
        placeholder="搜索商品"
        shape="round"
        readonly
        @click="goSearch"
      />
    </div>

    <!-- 分类栏 -->
    <div class="category-bar" v-if="categories.length > 0">
      <div class="category-scroll">
        <div
          class="category-item"
          :class="{ active: selectedCategoryPath === null }"
          @click="selectCategory(null)"
        >
          全部
        </div>
        <div
          v-for="cat in categories"
          :key="cat.id"
          class="category-item"
          :class="{ active: selectedCategoryPath === cat.path }"
          @click="selectCategory(cat.path)"
        >
          {{ cat.name }}
        </div>
      </div>
    </div>

    <!-- 可滚动内容区域 -->
    <div class="scroll-content" ref="scrollContainer" @scroll="handleScroll">
      <!-- 刷新区域 -->
	  <van-pull-refresh v-model="refresh" @refresh="onRefresh">
		  <!-- 轮播图 -->
		  <div class="swiper-section" v-if="banners.length > 0">
		    <van-swipe :autoplay="3000" lazy-render>
		      <van-swipe-item v-for="banner in banners" :key="banner.id">
		        <img :src="banner.image" class="swipe-image" @click="handleBannerClick(banner)" />
		      </van-swipe-item>
		    </van-swipe>
		  </div>
		  
		  <!-- 商品瀑布流 -->
		  <div class="product-waterfall">
		    <div class="waterfall-column">
		      <ProductCard
		        v-for="product in leftProducts"
		        :key="product.id"
		        :product="product"
		        @click="goProduct(product)"
		        @add-cart="quickAddCart(product)"
		      />
		    </div>
		    <div class="waterfall-column">
		      <ProductCard
		        v-for="product in rightProducts"
		        :key="product.id"
		        :product="product"
		        @click="goProduct(product)"
		        @add-cart="quickAddCart(product)"
		      />
		    </div>
		  </div>
		  
		  <!-- 加载状态 -->
		  <div v-if="loading" class="loading-section">
		    <van-loading type="spinner" />
		  </div>
		  
		  <!-- 没有更多 -->
		  <div v-if="!loading && !hasMore && products.length > 0" class="no-more">
		    没有更多了
		  </div>
		  
		  <!-- 空状态 -->
		  <van-empty v-if="!loading && products.length === 0" description="暂无商品" />
	  </van-pull-refresh>
      
    </div>

    <!-- SKU 选择弹窗 -->
    <SkuSelector
      v-model:show="showSkuSelector"
      :product-id="selectedProductId"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import homeApi from '@/api/home'
import categoryApi from '@/api/category'
import SkuSelector from '@/components/SkuSelector.vue'
import ProductCard from '@/components/ProductCard.vue'
import type { Product, Category, Banner } from '@/types'

const router = useRouter()

const searchValue = ref('')
const loading = ref(false)
const banners = ref<Banner[]>([])
const products = ref<Product[]>([])
const categories = ref<Category[]>([])
const selectedCategoryPath = ref<string | null>(null)
const scrollContainer = ref<HTMLElement | null>(null)

// 下啦刷新
const refresh = ref(false)

// SKU 选择弹窗
const showSkuSelector = ref(false)
const selectedProductId = ref('')

// 分页
const page = ref(1)
const hasMore = ref(true)

// 瀑布流：左右两列分配
const leftProducts = computed(() => {
  return products.value.filter((_, index) => index % 2 === 0)
})

const rightProducts = computed(() => {
  return products.value.filter((_, index) => index % 2 === 1)
})

// 跳转搜索
const goSearch = () => {
  router.push({ name: 'search' })
}

// 快速加入购物车
const quickAddCart = (product: Product) => {
  selectedProductId.value = product.id
  showSkuSelector.value = true
}

// 选择分类
const selectCategory = (categoryPath: string | null) => {
  if (selectedCategoryPath.value === categoryPath) return
  selectedCategoryPath.value = categoryPath
  // 重置分页，重新加载
  page.value = 1
  hasMore.value = true
  products.value = []
  loadHomeData()
}

// 轮播图点击
const handleBannerClick = (banner: Banner) => {
  if (banner.link) {
    window.location.href = banner.link
  }
}

// 跳转商品详情
const goProduct = (product: Product) => {
  router.push({ name: 'product-detail', params: { id: product.id } })
}

// 加载首页数据
const loadHomeData = async (isLoadMore = false) => {
  if (loading.value) return
  if (isLoadMore && !hasMore.value) return
  refreshProduct(isLoadMore)
}

const onRefresh = () => {
	console.log('触发了刷新')
	// 重置分页
	page.value = 1
	hasMore.value = true
	refreshProduct(false)
}

const refreshProduct = async (isLoadMore = false) => {
	loading.value = true
	try {
	  const params: Record<string, any> = { page: page.value }
	  if (selectedCategoryPath.value) {
	    params.category_path = selectedCategoryPath.value
	  }
	  const response = await homeApi.getHomeData(params)
	  if (response.data.success) {
	    if (!isLoadMore) {
	      banners.value = response.data.data.banners || []
	    }
	    
	    const newProducts = response.data.data.products || []
	    if (isLoadMore) {
	      products.value = [...products.value, ...newProducts]
	    } else {
	      products.value = newProducts
	    }
	    
	    // 判断是否还有更多
	    const pagination = response.data.meta?.pagination
	    if (pagination) {
	      hasMore.value = page.value < pagination.total_pages
	    } else {
	      // 如果没有分页信息，根据返回数量判断
	      hasMore.value = newProducts.length > 0
	    }
	  }
	} catch (error) {
	  console.error('加载首页数据失败:', error)
	} finally {
	  loading.value = false
	  refresh.value = false
	}
}

// 滚动加载更多
const handleScroll = () => {
  if (!scrollContainer.value) return
  
  const { scrollTop, scrollHeight, clientHeight } = scrollContainer.value
  // 距离底部 100px 时加载更多
  if (scrollHeight - scrollTop - clientHeight < 100) {
    if (!loading.value && hasMore.value) {
      page.value++
      loadHomeData(true)
    }
  }
}

// 加载分类列表
const loadCategories = async () => {
  try {
    const response = await categoryApi.getCategories()
    if (response.data.success) {
      categories.value = response.data.data.categories || []
    }
  } catch (error) {
    console.error('加载分类失败:', error)
  }
}

onMounted(() => {
  loadCategories()
  loadHomeData()
})
</script>

<style scoped lang="scss">
.home-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.category-bar {
  flex-shrink: 0;
  display: flex;
  align-items: center;
  background-color: #fff;
  border-bottom: 1px solid #f5f5f5;
  
  .category-scroll {
    flex: 1;
    display: flex;
    overflow-x: auto;
    padding: 10px 12px;
    gap: 12px;
    -webkit-overflow-scrolling: touch;
    
    &::-webkit-scrollbar {
      display: none;
    }
  }
  
  .category-item {
    flex-shrink: 0;
    padding: 6px 14px;
    font-size: 13px;
    color: var(--text-color);
    background-color: #f5f5f5;
    border-radius: 16px;
    white-space: nowrap;
    transition: all 0.2s;
    
    &.active {
      color: #fff;
      background-color: var(--primary-color);
    }
  }
}

.search-bar {
  flex-shrink: 0;
  background-color: #fff;
  padding: 8px 12px;
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
}

.swiper-section {
  .swipe-image {
    width: 100%;
    height: 160px;
    object-fit: cover;
  }
}

.product-waterfall {
  display: flex;
  gap: 8px;
  padding: 12px;
  
  .waterfall-column {
    flex: 1;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
}

.loading-section {
  display: flex;
  justify-content: center;
  padding: 24px;
}

.no-more {
  margin-top: 10px;
  margin-bottom: 20px;
  text-align: center;
  font-size: 13px;
  color: var(--text-color-secondary);
}
</style>
