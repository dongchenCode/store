<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>管理会场商品</h1>
          <p v-if="venue">{{ venue.title }}</p>
        </div>
        <div class="d-flex gap-3">
          <v-btn variant="outlined" :to="{ name: 'venues' }">
            返回列表
          </v-btn>
          <v-btn color="primary" @click="showAddDialog = true">
            <v-icon start>mdi-plus</v-icon>
            添加商品
          </v-btn>
        </div>
      </div>
    </div>

    <!-- 会场信息卡片 -->
    <v-card v-if="venue" class="mb-4">
      <v-card-text>
        <div class="d-flex align-center gap-4">
          <v-img
            v-if="venue.cover_images && venue.cover_images.length > 0"
            :src="venue.cover_images[0]"
            width="80"
            height="80"
            cover
            class="rounded"
          />
          <div v-else class="placeholder-image rounded d-flex align-center justify-center">
            <v-icon size="32" color="grey">mdi-image</v-icon>
          </div>
          <div class="flex-grow-1">
            <div class="text-h6">{{ venue.title }}</div>
            <div class="text-body-2 text-grey">
              {{ venue.section_name }} · {{ venue.products_count }} 个商品
            </div>
            <div v-if="venue.description" class="text-caption text-grey mt-1">{{ venue.description }}</div>
          </div>
        </div>
      </v-card-text>
    </v-card>

    <!-- 商品列表 -->
    <v-card>
      <v-card-title class="d-flex justify-space-between align-center">
        <span>商品列表</span>
        <span class="text-body-2 text-grey">拖拽可调整排序</span>
      </v-card-title>
      <v-divider />

      <div v-if="loading" class="pa-6 text-center">
        <v-progress-circular indeterminate color="primary" />
      </div>

      <div v-else-if="products.length === 0" class="pa-6 text-center text-grey">
        <v-icon size="48" color="grey-lighten-1">mdi-package-variant</v-icon>
        <div class="mt-2">暂无商品，点击上方按钮添加</div>
      </div>

      <v-list v-else class="product-list">
        <draggable
          v-model="products"
          item-key="id"
          handle=".drag-handle"
          @end="handleDragEnd"
        >
          <template #item="{ element: product }">
            <v-list-item class="product-item">
              <template #prepend>
                <v-icon class="drag-handle mr-3" color="grey">mdi-drag</v-icon>
                <v-img
                  :src="product.images?.[0] || ''"
                  width="60"
                  height="60"
                  cover
                  class="rounded mr-3"
                >
                  <template #placeholder>
                    <div class="d-flex align-center justify-center fill-height bg-grey-lighten-3">
                      <v-icon color="grey">mdi-image</v-icon>
                    </div>
                  </template>
                </v-img>
              </template>

              <v-list-item-title>{{ product.name }}</v-list-item-title>
              <v-list-item-subtitle>
                <span class="text-primary font-weight-medium">¥{{ product.price }}</span>
                <span class="mx-2">·</span>
                <span>库存: {{ product.stock }}</span>
              </v-list-item-subtitle>

              <template #append>
                <v-chip
                  :color="getStatusColor(product.status)"
                  size="x-small"
                  class="mr-3"
                >
                  {{ getStatusText(product.status) }}
                </v-chip>
                <v-btn
                  icon="mdi-delete"
                  variant="text"
                  color="error"
                  size="small"
                  @click="confirmRemove(product)"
                />
              </template>
            </v-list-item>
          </template>
        </draggable>
      </v-list>
    </v-card>

    <!-- 添加商品对话框 -->
    <v-dialog v-model="showAddDialog" max-width="800" persistent>
      <v-card>
        <v-card-title class="d-flex justify-space-between align-center">
          <span>添加商品到会场</span>
          <v-btn icon="mdi-close" variant="text" @click="showAddDialog = false" />
        </v-card-title>
        <v-divider />

        <v-card-text class="pa-4">
          <v-text-field
            v-model="searchQuery"
            label="搜索商品"
            placeholder="输入商品名称搜索"
            prepend-inner-icon="mdi-magnify"
            clearable
            hide-details
            class="mb-4"
            @update:model-value="searchProducts"
          />

          <div v-if="searchLoading" class="pa-4 text-center">
            <v-progress-circular indeterminate size="24" />
          </div>

          <div v-else-if="searchResults.length === 0 && searchQuery" class="pa-4 text-center text-grey">
            未找到匹配的商品
          </div>

          <v-list v-else-if="searchResults.length > 0" class="max-h-400">
            <v-list-item
              v-for="product in searchResults"
              :key="product.id"
              :class="{ 'bg-primary-lighten-5': selectedProducts.includes(product.id) }"
              @click="toggleSelect(product.id)"
            >
              <template #prepend>
                <v-checkbox
                  :model-value="selectedProducts.includes(product.id)"
                  hide-details
                  class="mr-2"
                  @click.stop="toggleSelect(product.id)"
                />
                <v-img
                  :src="product.images?.[0] || ''"
                  width="50"
                  height="50"
                  cover
                  class="rounded mr-3"
                />
              </template>

              <v-list-item-title>{{ product.name }}</v-list-item-title>
              <v-list-item-subtitle v-if="product.title" class="text-truncate">
                {{ product.title }}
              </v-list-item-subtitle>
              <v-list-item-subtitle>
                <span class="text-error font-weight-medium">{{ formatPriceRange(product) }}</span>
              </v-list-item-subtitle>
            </v-list-item>
          </v-list>

          <!-- 已选商品列表 -->
          <div v-if="selectedProductsList.length > 0" class="mt-4">
            <div class="text-subtitle-2 mb-2 d-flex align-center">
              <span>已选择 {{ selectedProductsList.length }} 个商品</span>
              <v-btn
                variant="text"
                size="small"
                color="error"
                class="ml-2"
                @click="clearSelectedProducts"
              >
                清空
              </v-btn>
            </div>
            <v-list density="compact" class="selected-products-list rounded border">
              <v-list-item
                v-for="product in selectedProductsList"
                :key="product.id"
              >
                <template #prepend>
                  <v-img
                    :src="product.images?.[0] || ''"
                    width="40"
                    height="40"
                    cover
                    class="rounded mr-3"
                  />
                </template>

                <v-list-item-title class="text-body-2">{{ product.name }}</v-list-item-title>
                <v-list-item-subtitle>
                  <span class="text-error">{{ formatPriceRange(product) }}</span>
                </v-list-item-subtitle>

                <template #append>
                  <v-btn
                    icon="mdi-close"
                    size="small"
                    variant="text"
                    @click="toggleSelect(product.id)"
                  />
                </template>
              </v-list-item>
            </v-list>
          </div>
        </v-card-text>

        <v-divider />
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showAddDialog = false">取消</v-btn>
          <v-btn
            color="primary"
            :loading="addingProducts"
            :disabled="selectedProducts.length === 0"
            @click="addSelectedProducts"
          >
            添加 ({{ selectedProducts.length }})
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 删除确认对话框 -->
    <v-dialog v-model="showRemoveDialog" max-width="400">
      <v-card>
        <v-card-title>移除商品</v-card-title>
        <v-card-text>
          确定要将「{{ productToRemove?.name }}」从会场中移除吗？
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showRemoveDialog = false">取消</v-btn>
          <v-btn color="error" :loading="removing" @click="removeProduct">
            移除
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import draggable from 'vuedraggable'
import venuesApi, { type Venue, type VenueProduct } from '@/api/venues'
import { productApi, type Product } from '@/api/products'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'
import { debounce } from 'lodash-es'

const route = useRoute()
const toast = useToastStore()

const venueId = computed(() => route.params.id as string)

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '会场管理', to: { name: 'venues' } },
  { title: '管理商品', disabled: true },
])

// 状态
const loading = ref(false)
const venue = ref<Venue | null>(null)
const products = ref<VenueProduct[]>([])

// 添加商品对话框
const showAddDialog = ref(false)
const searchQuery = ref('')
const searchLoading = ref(false)
const searchResults = ref<Product[]>([])
const selectedProducts = ref<string[]>([])
const selectedProductsMap = ref<Map<string, Product>>(new Map())
const addingProducts = ref(false)

// 已选商品列表
const selectedProductsList = computed(() => Array.from(selectedProductsMap.value.values()))

// 移除商品对话框
const showRemoveDialog = ref(false)
const productToRemove = ref<VenueProduct | null>(null)
const removing = ref(false)

// 商品状态颜色
const getStatusColor = (status: string) => {
  const colors: Record<string, string> = {
    draft: 'default',
    pending_review: 'warning',
    active: 'success',
    inactive: 'grey',
    rejected: 'error',
    banned: 'error',
  }
  return colors[status] || 'default'
}

// 商品状态文本
const getStatusText = (status: string) => {
  const texts: Record<string, string> = {
    draft: '草稿',
    pending_review: '待审核',
    active: '已上架',
    inactive: '已下架',
    rejected: '已拒绝',
    banned: '已禁售',
  }
  return texts[status] || status
}

// 格式化价格区间
const formatPriceRange = (product: any) => {
  const priceRange = product.price_range
  if (priceRange && priceRange.min !== undefined && priceRange.max !== undefined) {
    if (priceRange.min === priceRange.max) {
      return `¥${priceRange.min}`
    }
    return `¥${priceRange.min} - ¥${priceRange.max}`
  }
  return `¥${product.price || 0}`
}

// 加载会场详情
const loadVenue = async () => {
  try {
    const response = await venuesApi.get(venueId.value)
    if (response.data.success) {
      venue.value = response.data.data.venue
    }
  } catch (error) {
    console.error('加载会场详情失败:', error)
    toast.error('加载会场详情失败')
  }
}

// 加载会场商品
const loadProducts = async () => {
  loading.value = true
  try {
    const response = await venuesApi.getProducts(venueId.value)
    if (response.data.success) {
      products.value = response.data.data.products
    }
  } catch (error) {
    console.error('加载商品列表失败:', error)
    toast.error('加载商品列表失败')
  } finally {
    loading.value = false
  }
}

// 搜索商品（防抖）- 只搜索本商户已上架的商品
const searchProducts = debounce(async () => {
  if (!searchQuery.value) {
    searchResults.value = []
    return
  }

  searchLoading.value = true
  try {
    const response = await productApi.list({ keyword: searchQuery.value, status: 'active', per_page: 20 })
    if (response.data.success) {
      // 过滤掉已添加的商品
      const existingIds = products.value.map((p: VenueProduct) => p.id)
      searchResults.value = response.data.data.products.filter(
        (p: Product) => !existingIds.includes(p.id)
      )
    }
  } catch (error) {
    console.error('搜索商品失败:', error)
  } finally {
    searchLoading.value = false
  }
}, 300)

// 切换选择商品
const toggleSelect = (productId: string) => {
  const index = selectedProducts.value.indexOf(productId)
  if (index === -1) {
    selectedProducts.value.push(productId)
    // 从搜索结果中找到商品并加入 Map
    const product = searchResults.value.find((p: Product) => p.id === productId)
    if (product) {
      selectedProductsMap.value.set(productId, product)
    }
  } else {
    selectedProducts.value.splice(index, 1)
    selectedProductsMap.value.delete(productId)
  }
}

// 清空已选商品
const clearSelectedProducts = () => {
  selectedProducts.value = []
  selectedProductsMap.value.clear()
}

// 添加选中的商品
const addSelectedProducts = async () => {
  if (selectedProducts.value.length === 0) return

  addingProducts.value = true
  try {
    await venuesApi.addProducts(venueId.value, selectedProducts.value)
    toast.success('添加成功')
    showAddDialog.value = false
    selectedProducts.value = []
    selectedProductsMap.value.clear()
    searchQuery.value = ''
    searchResults.value = []
    await loadProducts()
    await loadVenue()
  } catch (error: any) {
    console.error('添加商品失败:', error)
    const message = error.response?.data?.message || '添加失败'
    toast.error(message)
  } finally {
    addingProducts.value = false
  }
}

// 确认移除商品
const confirmRemove = (product: VenueProduct) => {
  productToRemove.value = product
  showRemoveDialog.value = true
}

// 移除商品
const removeProduct = async () => {
  if (!productToRemove.value) return

  removing.value = true
  try {
    await venuesApi.removeProduct(venueId.value, productToRemove.value.id)
    toast.success('移除成功')
    showRemoveDialog.value = false
    productToRemove.value = null
    await loadProducts()
    await loadVenue()
  } catch (error: any) {
    console.error('移除商品失败:', error)
    const message = error.response?.data?.message || '移除失败'
    toast.error(message)
  } finally {
    removing.value = false
  }
}

// 拖拽结束，重新排序
const handleDragEnd = async () => {
  const productIds = products.value.map((p: VenueProduct) => p.id)
  try {
    await venuesApi.reorderProducts(venueId.value, productIds)
    toast.success('排序已保存')
  } catch (error) {
    console.error('保存排序失败:', error)
    toast.error('保存排序失败')
    // 重新加载以恢复原顺序
    await loadProducts()
  }
}

onMounted(() => {
  loadVenue()
  loadProducts()
})
</script>

<style scoped>
.page-container {
  max-width: 1200px;
  margin: 0 auto;
  padding: 24px;
}

.page-header {
  margin-bottom: 24px;
}

.page-header h1 {
  margin: 0 0 4px 0;
  font-size: 24px;
  font-weight: 500;
}

.page-header p {
  margin: 0;
  color: rgba(0, 0, 0, 0.6);
}

.gap-3 {
  gap: 12px;
}

.gap-4 {
  gap: 16px;
}

.placeholder-image {
  width: 80px;
  height: 80px;
  background-color: #f5f5f5;
}

.product-list {
  padding: 0;
}

.product-item {
  border-bottom: 1px solid #eee;
}

.product-item:last-child {
  border-bottom: none;
}

.drag-handle {
  cursor: grab;
}

.drag-handle:active {
  cursor: grabbing;
}

.max-h-400 {
  max-height: 400px;
  overflow-y: auto;
}
</style>
