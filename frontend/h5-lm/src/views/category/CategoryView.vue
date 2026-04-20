<template>
  <div class="category-page">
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

    <!-- 一级分类横向滚动 -->
    <div class="primary-categories" v-if="categories.length > 0">
      <div class="category-scroll">
        <div
          v-for="cat in categories"
          :key="cat.id"
          class="category-item"
          :class="{ active: activeCategory === cat.id }"
          @click="selectCategory(cat)"
        >
          <div class="category-icon">
            <van-image v-if="cat.icon" :src="cat.icon" fit="cover" round />
            <van-icon v-else name="apps-o" />
          </div>
          <div class="category-name">{{ cat.name }}</div>
        </div>
      </div>
    </div>

    <!-- 二级分类 + 商品区域 -->
    <div class="category-layout">
      <!-- 左侧二级分类 -->
      <div class="category-sidebar" v-if="subCategories.length > 0">
        <div
          class="sidebar-item"
          :class="{ active: !activeSubCategory }"
          @click="selectSubCategory(null)"
        >
          全部
        </div>
        <div
          v-for="sub in subCategories"
          :key="sub.id"
          class="sidebar-item"
          :class="{ active: activeSubCategory === sub.id }"
          @click="selectSubCategory(sub)"
        >
          {{ sub.name }}
        </div>
      </div>

      <!-- 右侧商品列表 -->
      <div class="category-content">
        <van-list
          v-model:loading="loading"
          :finished="finished"
          :finished-text="products.length > 0 ? '没有更多了' : ''"
          @load="loadProducts"
        >
          <div class="product-grid">
            <ProductCard
              v-for="product in products"
              :key="product.id"
              :product="product"
              @click="goProduct(product)"
              @add-cart="quickAddCart(product)"
            />
          </div>
        </van-list>

        <!-- 空状态 -->
        <van-empty v-if="!loading && finished && products.length === 0" description="暂无商品" />
      </div>
    </div>

    <!-- SKU 选择弹窗 -->
    <SkuSelector
      v-model:show="showSkuSelector"
      :product-id="selectedProductId"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, watch } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import categoryApi from '@/api/category'
import SkuSelector from '@/components/SkuSelector.vue'
import ProductCard from '@/components/ProductCard.vue'
import type { Product, Category } from '@/types'

const router = useRouter()
const route = useRoute()

const searchValue = ref('')
const categories = ref<Category[]>([])
const activeCategory = ref<string | null>(null)
const activeCategoryPath = ref<string>('')
const subCategories = ref<Category[]>([])
const activeSubCategory = ref<string | null>(null)

const products = ref<Product[]>([])
const loading = ref(false)
const finished = ref(false)
const page = ref(1)

// SKU 选择弹窗
const showSkuSelector = ref(false)
const selectedProductId = ref('')

// 跳转搜索
const goSearch = () => {
  router.push({ name: 'search' })
}

// 选择一级分类
const selectCategory = (cat: any) => {
  if (activeCategory.value === cat.id) return
  
  activeCategory.value = cat.id
  activeCategoryPath.value = cat.path
  subCategories.value = cat.children || []
  activeSubCategory.value = null
  
  // 重置并加载商品
  resetAndLoad()
  
  // 更新路由
  router.replace({ query: { category: cat.id } })
}

// 选择二级分类
const selectSubCategory = (sub: any | null) => {
  activeSubCategory.value = sub ? sub.id : null
  resetAndLoad()
}

// 重置并加载商品
const resetAndLoad = () => {
  products.value = []
  page.value = 1
  finished.value = false
  loading.value = false
  loadProducts()
}

// 加载商品
const loadProducts = async () => {
  if (!activeCategory.value) {
    finished.value = true
    return
  }
  
  if (loading.value || finished.value) return
  
  loading.value = true
  try {
    const categoryId = activeSubCategory.value || activeCategory.value
    const response = await categoryApi.getProducts(categoryId, page.value)
    
    if (response.data.success) {
      const newProducts = response.data.data.products || []
      products.value.push(...newProducts)
      
      if (newProducts.length < 20) {
        finished.value = true
      } else {
        page.value++
      }
    } else {
      finished.value = true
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
  router.push({ name: 'product-detail', params: { id: product.id } })
}

// 快速加入购物车
const quickAddCart = (product: any) => {
  selectedProductId.value = product.id
  showSkuSelector.value = true
}

// 加载分类
const loadCategories = async () => {
  try {
    const response = await categoryApi.getCategories()
    if (response.data.success) {
      categories.value = response.data.data.categories || []
      
      // 设置默认选中
      if (categories.value.length > 0) {
        const queryCat = route.query.category as string | undefined
        const defaultCat = queryCat 
          ? categories.value.find(c => c.id === queryCat) 
          : categories.value[0]
        
        if (defaultCat) {
          selectCategory(defaultCat)
        }
      }
    }
  } catch (error) {
    console.error('加载分类失败:', error)
  }
}

onMounted(() => {
  loadCategories()
})

// 监听路由变化
watch(() => route.query.category, (newVal) => {
  if (newVal && categories.value.length > 0) {
    const cat = categories.value.find(c => c.id === newVal)
    if (cat && cat.id !== activeCategory.value) {
      selectCategory(cat)
    }
  }
})
</script>

<style scoped lang="scss">
.category-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.search-bar {
  flex-shrink: 0;
  background-color: #fff;
  padding: 8px 12px;
}

.primary-categories {
  flex-shrink: 0;
  background-color: #fff;
  border-bottom: 1px solid var(--border-color);
  
  .category-scroll {
    display: flex;
    overflow-x: auto;
    padding: 12px 8px;
    gap: 16px;
    -webkit-overflow-scrolling: touch;
    
    &::-webkit-scrollbar {
      display: none;
    }
  }
  
  .category-item {
    flex-shrink: 0;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 6px;
    min-width: 56px;
    
    .category-icon {
      width: 44px;
      height: 44px;
      border-radius: 50%;
      background-color: #f5f5f5;
      display: flex;
      align-items: center;
      justify-content: center;
      overflow: hidden;
      
      .van-image {
        width: 100%;
        height: 100%;
      }
      
      .van-icon {
        font-size: 22px;
        color: #999;
      }
    }
    
    .category-name {
      font-size: 12px;
      color: var(--text-color);
      white-space: nowrap;
    }
    
    &.active {
      .category-icon {
        background-color: var(--primary-color);
        
        .van-icon {
          color: #fff;
        }
      }
      
      .category-name {
        color: var(--primary-color);
        font-weight: 500;
      }
    }
  }
}

.category-layout {
  flex: 1;
  display: flex;
  overflow: hidden;
}

.category-sidebar {
  width: 80px;
  background-color: #f7f8fa;
  overflow-y: auto;
  flex-shrink: 0;
  -webkit-overflow-scrolling: touch;
  
  .sidebar-item {
    padding: 12px 8px;
    font-size: 12px;
    text-align: center;
    color: var(--text-color);
    border-left: 3px solid transparent;
    
    &.active {
      background-color: #fff;
      color: var(--primary-color);
      border-left-color: var(--primary-color);
      font-weight: 500;
    }
  }
}

.category-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
  background-color: #fff;
}

.product-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 8px;
  padding: 8px;
}
</style>
