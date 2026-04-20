<template>
  <div class="search-page">
    <!-- 搜索栏 -->
    <div class="search-header">
      <van-search
        v-model="keyword"
        placeholder="搜索商品"
        autofocus
        @search="handleSearch"
      />
    </div>

    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 搜索历史 -->
      <div v-if="!keyword && searchHistory.length > 0" class="history-section">
      <div class="section-header">
        <span>搜索历史</span>
        <van-icon name="delete-o" @click="clearHistory" />
      </div>
      <div class="history-tags">
        <van-tag
          v-for="item in searchHistory"
          :key="item"
          size="medium"
          @click="searchByKeyword(item)"
        >
          {{ item }}
        </van-tag>
      </div>
    </div>

    <!-- 搜索结果 -->
    <div v-if="hasSearched" class="result-section">
      <van-list
        v-model:loading="loading"
        :finished="finished"
        :finished-text="products.length > 0 ? '没有更多了' : ''"
        @load="loadProducts"
      >
        <div class="product-list">
          <ProductListItem
            v-for="product in products"
            :key="product.id"
            :product="product"
            @click="goProduct(product)"
            @add-cart="quickAddCart(product)"
          />
        </div>
      </van-list>

      <!-- 空结果 -->
      <van-empty v-if="!loading && products.length === 0" description="没有找到相关商品" />
    </div>

    <!-- SKU 选择弹窗 -->
    <SkuSelector
      v-model:show="showSkuSelector"
      :product-id="selectedProductId"
    />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import productApi from '@/api/product'
import SkuSelector from '@/components/SkuSelector.vue'
import ProductListItem from '@/components/ProductListItem.vue'
import type { Product } from '@/types'

const router = useRouter()

const keyword = ref('')
const searchHistory = ref<string[]>([])
const hasSearched = ref(false)
const products = ref<Product[]>([])
const loading = ref(false)
const finished = ref(false)
const page = ref(1)
// SKU 选择弹窗
const showSkuSelector = ref(false)
const selectedProductId = ref('')
const HISTORY_KEY = 'h5_search_history'

// 加载历史记录
const loadHistory = () => {
  try {
    const stored = localStorage.getItem(HISTORY_KEY)
    if (stored) {
      searchHistory.value = JSON.parse(stored)
    }
  } catch {
    // ignore
  }
}

// 保存历史记录
const saveHistory = (kw: string) => {
  if (!kw.trim()) return
  
  const history = searchHistory.value.filter(h => h !== kw)
  history.unshift(kw)
  searchHistory.value = history.slice(0, 10) // 最多保存10条
  localStorage.setItem(HISTORY_KEY, JSON.stringify(searchHistory.value))
}

// 清空历史
const clearHistory = () => {
  searchHistory.value = []
  localStorage.removeItem(HISTORY_KEY)
}

// 搜索
const handleSearch = () => {
  if (!keyword.value.trim()) return
  
  saveHistory(keyword.value.trim())
  hasSearched.value = true
  products.value = []
  page.value = 1
  finished.value = false
  loadProducts()
}

// 点击历史关键词搜索
const searchByKeyword = (kw: string) => {
  keyword.value = kw
  handleSearch()
}

// 加载商品
const loadProducts = async () => {
  if (loading.value || finished.value) return
  
  loading.value = true
  try {
    const response = await productApi.search(keyword.value, page.value)
    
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
    console.error('搜索失败:', error)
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

// 返回
const goBack = () => {
  router.back()
}

onMounted(() => {
  loadHistory()
})
</script>

<style scoped lang="scss">
.search-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.search-header {
  flex-shrink: 0;
  background-color: #fff;
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
}

.history-section {
  background-color: #fff;
  padding: 12px;
  
  .section-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 12px;
    font-size: 14px;
    color: var(--text-color);
    
    .van-icon {
      color: var(--text-color-secondary);
    }
  }
  
  .history-tags {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
  }
}

.result-section {
  padding: 12px;
}

.product-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}
</style>
