<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>商品市场</h1>
          <p>发现热销商品，一键复制开卖</p>
        </div>
        <div class="d-flex align-center ga-4">
          <v-switch
            v-model="excludeOwn"
            label="排除自己的商品"
            hide-details
            density="compact"
            color="primary"
            @update:model-value="loadProducts"
          />
          <v-chip color="primary" variant="tonal" size="large">
            <v-icon start>mdi-package-variant</v-icon>
            共 {{ pagination.total_count }} 个商品
          </v-chip>
        </div>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="searchKeyword"
        placeholder="搜索商品名称"
        prepend-inner-icon="mdi-magnify"
        hide-details
        clearable
        autocomplete="off"
        variant="outlined"
        rounded="lg"
        style="max-width: 280px"
        @keyup.enter="loadProducts"
        @click:clear="searchKeyword = ''; loadProducts()"
      />
      <v-select
        v-model="sortBy"
        :items="sortOptions"
        placeholder="排序方式"
        hide-details
        variant="outlined"
        rounded="lg"
        style="max-width: 150px"
        @update:model-value="loadProducts"
      />
      <v-select
        v-model="categoryFilter"
        :items="categoryOptions"
        item-title="label"
        item-value="path"
        placeholder="分类筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 280px"
        @update:model-value="loadProducts"
      >
        <template #selection="{ item }">
          <span>{{ item.raw.path }}</span>
        </template>
        <template #item="{ item, props: itemProps }">
          <v-list-item v-bind="itemProps">
            <template #title>
              <span>{{ item.raw.label }}</span>
            </template>
            <template #subtitle>
              <span class="text-caption text-grey">{{ item.raw.path }}</span>
            </template>
          </v-list-item>
        </template>
      </v-select>
      <v-text-field
        v-model.number="minPrice"
        placeholder="最低价格"
        type="number"
        variant="outlined"
        rounded="lg"
        hide-details
        style="max-width: 120px"
        @blur="loadProducts"
      />
      <v-text-field
        v-model.number="maxPrice"
        placeholder="最高价格"
        type="number"
        variant="outlined"
        rounded="lg"
        hide-details
        style="max-width: 120px"
        @blur="loadProducts"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="loadProducts">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <!-- 商品列表 -->
    <div v-if="loading" class="text-center py-12">
      <v-progress-circular indeterminate color="primary" size="48" />
      <div class="mt-4 text-grey">加载中...</div>
    </div>

    <div v-else-if="products.length === 0" class="text-center py-12">
      <v-icon size="64" color="grey-lighten-1" class="mb-4">mdi-store-off</v-icon>
      <div class="text-h6 text-grey">暂无商品</div>
      <div class="text-body-2 text-grey-lighten-1 mt-2">市场上还没有上架的商品</div>
    </div>

    <v-row v-else>
      <v-col
        v-for="product in products"
        :key="product.id"
        cols="12"
        sm="6"
        md="4"
        lg="3"
      >
        <v-card class="product-card" elevation="2">
          <!-- 商品图片 -->
          <v-img
            :src="product.images?.[0] || '/placeholder.png'"
            height="200"
            cover
            class="product-image"
            @click="viewDetail(product)"
          >
            <template #placeholder>
              <div class="d-flex align-center justify-center fill-height bg-grey-lighten-3">
                <v-icon size="48" color="grey">mdi-image</v-icon>
              </div>
            </template>
          </v-img>

          <v-card-text class="pb-2">
            <!-- 商品名称 -->
            <div class="text-subtitle-1 font-weight-medium text-truncate mb-1">
              {{ product.title || product.name }}
            </div>

            <!-- 商户信息 -->
            <div class="d-flex align-center mb-2">
              <v-avatar size="20" class="mr-2">
                <v-img v-if="product.merchant?.logo" :src="product.merchant.logo" />
                <v-icon v-else size="20" color="grey">mdi-store</v-icon>
              </v-avatar>
              <span class="text-caption text-grey">{{ product.merchant?.name || '未知商户' }}</span>
            </div>

            <!-- 价格 -->
            <div class="d-flex align-center justify-space-between">
              <div>
                <span class="text-h6 text-primary font-weight-bold">¥{{ product.price_range.min.toFixed(2) }}</span>
                <span v-if="product.price_range.min !== product.price_range.max" class="text-body-2 text-primary">
                  ~ ¥{{ product.price_range.max.toFixed(2) }}
                </span>
              </div>
              <span class="text-caption text-grey">销量 {{ product.sales_count || 0 }}</span>
            </div>

            <!-- 分类 -->
            <div v-if="product.category_path" class="mt-2">
              <v-chip size="x-small" variant="outlined" color="grey">
                {{ product.category_path }}
              </v-chip>
            </div>
          </v-card-text>

          <v-divider />

          <v-card-actions>
            <v-btn
              variant="text"
              color="primary"
              size="small"
              @click="viewDetail(product)"
            >
              <v-icon start size="16">mdi-eye</v-icon>
              查看详情
            </v-btn>
            <v-spacer />
            <v-btn
              variant="tonal"
              color="success"
              size="small"
              :loading="copyingId === product.id"
              @click="handleCopy(product)"
            >
              <v-icon start size="16">mdi-content-copy</v-icon>
              卖同款
            </v-btn>
          </v-card-actions>
        </v-card>
      </v-col>
    </v-row>

    <!-- 分页 -->
    <div v-if="pagination.total_pages > 1" class="d-flex justify-center mt-6">
      <v-pagination
        v-model="currentPage"
        :length="pagination.total_pages"
        :total-visible="7"
        density="comfortable"
        @update:model-value="loadProducts"
      />
    </div>

    <!-- 商品详情对话框 -->
    <v-dialog v-model="detailDialog" max-width="800">
      <v-card v-if="selectedProduct">
        <v-card-title class="d-flex align-center pa-4 bg-grey-lighten-4">
          <span class="text-h6">商品详情</span>
          <v-spacer />
          <v-btn icon variant="text" size="small" @click="detailDialog = false">
            <v-icon>mdi-close</v-icon>
          </v-btn>
        </v-card-title>

        <v-divider />

        <v-card-text class="pa-6">
          <v-row>
            <!-- 商品图片 -->
            <v-col cols="12" md="5">
              <v-carousel
                v-if="selectedProduct.images?.length"
                height="280"
                show-arrows="hover"
                hide-delimiter-background
              >
                <v-carousel-item
                  v-for="(img, idx) in selectedProduct.images"
                  :key="idx"
                  :src="img"
                  cover
                />
              </v-carousel>
              <div v-else class="d-flex align-center justify-center bg-grey-lighten-3 rounded" style="height: 280px;">
                <v-icon size="64" color="grey">mdi-image</v-icon>
              </div>
            </v-col>

            <!-- 商品信息 -->
            <v-col cols="12" md="7">
              <h2 class="text-h5 mb-3">{{ selectedProduct.title || selectedProduct.name }}</h2>

              <div class="d-flex align-center mb-4">
                <v-avatar size="24" class="mr-2">
                  <v-img v-if="selectedProduct.merchant?.logo" :src="selectedProduct.merchant.logo" />
                  <v-icon v-else size="24" color="grey">mdi-store</v-icon>
                </v-avatar>
                <span class="text-body-2 text-grey">{{ selectedProduct.merchant?.name }}</span>
              </div>

              <div class="mb-4">
                <span class="text-h4 text-primary font-weight-bold">¥{{ selectedProduct.price?.toFixed(2) }}</span>
                <span
                  v-if="selectedProduct.original_price && selectedProduct.original_price > selectedProduct.price"
                  class="text-body-1 text-decoration-line-through text-grey ml-3"
                >
                  ¥{{ selectedProduct.original_price.toFixed(2) }}
                </span>
              </div>

              <v-list density="compact" class="bg-transparent">
                <v-list-item class="px-0">
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-tag-outline</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">
                    <span class="text-grey">分类：</span>
                    {{ selectedProduct.category_path || '未分类' }}
                  </v-list-item-title>
                </v-list-item>

                <v-list-item class="px-0">
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-package-variant</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">
                    <span class="text-grey">库存：</span>
                    {{ selectedProduct.stock }}
                  </v-list-item-title>
                </v-list-item>

                <v-list-item class="px-0">
                  <template #prepend>
                    <v-icon color="grey" size="20" class="mr-3">mdi-chart-line</v-icon>
                  </template>
                  <v-list-item-title class="text-body-2">
                    <span class="text-grey">销量：</span>
                    {{ selectedProduct.sales_count }}
                  </v-list-item-title>
                </v-list-item>
              </v-list>

              <div v-if="selectedProduct.tags?.length" class="mt-4">
                <div class="text-caption text-grey mb-2">标签</div>
                <v-chip
                  v-for="tag in selectedProduct.tags"
                  :key="tag"
                  size="small"
                  class="mr-1 mb-1"
                  variant="tonal"
                >
                  {{ tag }}
                </v-chip>
              </div>
            </v-col>
          </v-row>

          <!-- 商品描述 -->
          <div v-if="selectedProduct.description" class="mt-6">
            <div class="text-subtitle-2 mb-2">商品描述</div>
            <div class="bg-grey-lighten-5 pa-4 rounded">
              <RichTextViewer :content="selectedProduct.description" />
            </div>
          </div>
        </v-card-text>

        <v-divider />

        <v-card-actions class="pa-4">
          <v-spacer />
          <v-btn variant="text" @click="detailDialog = false">关闭</v-btn>
          <v-btn
            color="success"
            variant="tonal"
            :loading="copyingId === selectedProduct.id"
            @click="handleCopy(selectedProduct)"
          >
            <v-icon start>mdi-content-copy</v-icon>
            卖同款
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 复制成功对话框 -->
    <v-dialog v-model="successDialog" max-width="400">
      <v-card>
        <v-card-text class="text-center pa-8">
          <v-icon size="64" color="success" class="mb-4">mdi-check-circle</v-icon>
          <h3 class="text-h6 mb-2">复制成功！</h3>
          <p class="text-body-2 text-grey mb-0">商品已复制到您的商品库，状态为草稿。</p>
        </v-card-text>
        <v-card-actions class="justify-center pb-6">
          <v-btn variant="text" @click="successDialog = false">继续浏览</v-btn>
          <v-btn color="primary" variant="tonal" @click="goToProducts">
            去商品管理
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { getMarketplaceList, copyProduct, type MarketplaceProduct } from '@/api/marketplace'
import { categoryApi, type CategoryTreeNode } from '@/api/categories'
import Breadcrumb from '@/components/Breadcrumb.vue'
import RichTextViewer from '@/components/RichTextViewer.vue'

const router = useRouter()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商品市场', disabled: true }
]

// 数据
const products = ref<MarketplaceProduct[]>([])
const loading = ref(false)
const currentPage = ref(1)
const pagination = reactive({
  current_page: 1,
  per_page: 20,
  total_pages: 1,
  total_count: 0
})

// 筛选条件
const searchKeyword = ref('')
const sortBy = ref('newest')
const categoryFilter = ref<string | null>(null)
const minPrice = ref<number | undefined>()
const maxPrice = ref<number | undefined>()
const excludeOwn = ref(true)

// 分类选项（平铺带缩进）
interface CategoryOption {
  path: string
  name: string
  label: string
  level: number
}
const loadingCategories = ref(false)
const categoryOptions = ref<CategoryOption[]>([])

// 排序选项
const sortOptions = [
  { title: '最新上架', value: 'newest' },
  { title: '价格从低到高', value: 'price_asc' },
  { title: '价格从高到低', value: 'price_desc' },
  { title: '销量优先', value: 'sales' }
]

// 详情对话框
const detailDialog = ref(false)
const selectedProduct = ref<MarketplaceProduct | null>(null)

// 复制状态
const copyingId = ref<string | null>(null)
const successDialog = ref(false)

// 加载商品列表
const loadProducts = async () => {
  loading.value = true
  try {
    const { data } = await getMarketplaceList({
      page: currentPage.value,
      per_page: 20,
      keyword: searchKeyword.value || undefined,
      category_path: categoryFilter.value || undefined,
      sort: sortBy.value as 'newest' | 'price_asc' | 'price_desc' | 'sales',
      min_price: minPrice.value,
      max_price: maxPrice.value,
      exclude_own: excludeOwn.value
    })

    if (data.success) {
      products.value = data.data.products
      pagination.current_page = data.meta.pagination.current_page
      pagination.per_page = data.meta.pagination.per_page
      pagination.total_pages = data.meta.pagination.total_pages
      pagination.total_count = data.meta.pagination.total_count
    }
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

// 查看详情
const viewDetail = (product: MarketplaceProduct) => {
  selectedProduct.value = product
  detailDialog.value = true
}

// 复制商品（卖同款）
const handleCopy = async (product: MarketplaceProduct) => {
  copyingId.value = product.id
  try {
    const { data } = await copyProduct(product.id)
    if (data.success) {
      detailDialog.value = false
      successDialog.value = true
    }
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    copyingId.value = null
  }
}

// 跳转到商品管理
const goToProducts = () => {
  successDialog.value = false
  router.push('/products')
}

// 加载分类列表（树形结构并平铺）
const loadCategories = async () => {
  loadingCategories.value = true
  try {
    const response = await categoryApi.tree()
    const tree: CategoryTreeNode[] = response.data.data.categories || []
    // 递归平铺树形数据，保留层级缩进
    const flattenTree = (nodes: CategoryTreeNode[], result: CategoryOption[] = []): CategoryOption[] => {
      nodes.forEach((node) => {
        const indent = '　'.repeat(node.level - 1)
        result.push({
          path: node.path,
          name: node.name,
          label: indent + node.name,
          level: node.level
        })
        if (node.children && node.children.length > 0) {
          flattenTree(node.children, result)
        }
      })
      return result
    }
    categoryOptions.value = flattenTree(tree)
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loadingCategories.value = false
  }
}

onMounted(() => {
  loadCategories()
  loadProducts()
})
</script>

<style scoped>
.page-container {
  padding: 24px;
}

.page-header {
  margin-bottom: 24px;
}

.page-header h1 {
  font-size: 1.5rem;
  font-weight: 500;
  margin: 0;
}

.page-header p {
  color: #757575;
  margin: 4px 0 0;
  font-size: 0.875rem;
}

.search-bar {
  display: flex;
  gap: 12px;
  align-items: center;
  margin-bottom: 24px;
  flex-wrap: wrap;
}

.product-card {
  transition: transform 0.2s, box-shadow 0.2s;
  cursor: pointer;
}

.product-card:hover {
  transform: translateY(-4px);
  box-shadow: 0 8px 16px rgba(0, 0, 0, 0.1) !important;
}

.product-image {
  cursor: pointer;
}
</style>
