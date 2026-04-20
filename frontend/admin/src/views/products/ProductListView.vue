<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>商品市场</h1>
          <p>查看所有商户上架的商品</p>
        </div>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="search"
        placeholder="搜索商品名称..."
        prepend-inner-icon="mdi-magnify"
        hide-details
        clearable
        autocomplete="off"
        style="max-width: 320px"
        @update:model-value="debouncedSearch"
      />
      <v-select
        v-model="statusFilter"
        :items="statusOptions"
        placeholder="状态筛选"
        hide-details
        clearable
        style="max-width: 160px"
        @update:model-value="fetchProducts"
      />
      <v-select
        v-model="categoryFilter"
        :items="categoryOptions"
        item-title="path"
        item-value="path"
        placeholder="分类筛选"
        hide-details
        clearable
        style="max-width: 240px"
        @update:model-value="fetchProducts"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchProducts">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="pagination.per_page"
      v-model:page="pagination.current_page"
      :headers="headers"
      :items="products"
      :items-length="pagination.total_count"
      :loading="loading"
      @update:options="fetchProducts"
    >
      <template #item.name="{ item }">
        <div class="d-flex align-center">
          <v-avatar
            v-if="item.images && item.images.length"
            size="40"
            rounded
            class="mr-3"
          >
            <v-img :src="item.images[0]" />
          </v-avatar>
          <div>
            <div class="d-flex align-center flex-wrap gap-1">
              <span class="font-weight-medium">{{ item.name }}</span>
              <v-chip
                v-for="tag in item.tags"
                :key="tag"
                size="x-small"
                variant="tonal"
                color="grey"
              >
                {{ tag }}
              </v-chip>
              <v-chip
                v-if="item.on_promotion"
                size="x-small"
                color="error"
              >
                {{ item.promotion_tag || '促销' }}
              </v-chip>
            </div>
            <div class="text-caption text-grey">{{ item.title }}</div>
          </div>
        </div>
      </template>

      <template #item.price="{ item }">
        <div class="text-no-wrap">
          <!-- 第一行：规格价格区间 -->
          <div>
            <span>¥{{ item.price_range.min.toFixed(2) }}</span>
            <span v-if="item.price_range.min !== item.price_range.max">
              ~ ¥{{ item.price_range.max.toFixed(2) }}
            </span>
          </div>
          <!-- 第二行：促销价区间（如果有促销） -->
          <div v-if="item.on_promotion && item.promotion_price_range" class="text-error font-weight-medium">
            <span>¥{{ item.promotion_price_range.min.toFixed(2) }}</span>
            <span v-if="item.promotion_price_range.min !== item.promotion_price_range.max">
              ~ ¥{{ item.promotion_price_range.max.toFixed(2) }}
            </span>
          </div>
        </div>
      </template>

      <template #item.merchant="{ item }">
        {{ item.merchant?.name || '-' }}
      </template>

      <template #item.category_path="{ item }">
        <v-chip
          v-if="item.category_path"
          size="small"
          variant="outlined"
          @click="filterByCategory(item.category_path)"
        >
          {{ item.category_path }}
        </v-chip>
        <span v-else class="text-grey">-</span>
      </template>

      <template #item.status="{ item }">
        <span :class="['status-badge', item.status]">
          {{ statusText(item.status) }}
        </span>
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex flex-nowrap">
          <v-btn
            icon
            variant="text"
            size="small"
            :to="{ name: 'product-detail', params: { id: item.id } }"
          >
            <v-icon>mdi-eye</v-icon>
          </v-btn>
          <v-btn
            v-if="item.status !== 'banned'"
            icon
            variant="text"
            size="small"
            color="error"
            @click="handleBan(item)"
          >
            <v-icon>mdi-cancel</v-icon>
            <v-tooltip activator="parent" location="top">封禁</v-tooltip>
          </v-btn>
          <v-btn
            v-else
            icon
            variant="text"
            size="small"
            color="success"
            @click="handleUnban(item)"
          >
            <v-icon>mdi-check</v-icon>
            <v-tooltip activator="parent" location="top">解禁</v-tooltip>
          </v-btn>
        </div>
      </template>
    </v-data-table-server>

  </div>
</template>

<script setup lang="ts">
import { ref, reactive, computed, onMounted } from 'vue'
import { productApi, type Product } from '@/api/products'
import { categoryApi, type Category } from '@/api/categories'
import { useToastStore } from '@/stores/toast'
import { useEnumsStore } from '@/stores/enums'
import Breadcrumb from '@/components/Breadcrumb.vue'

const toast = useToastStore()
const enumsStore = useEnumsStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商品市场', disabled: true },
]

const headers = [
  { title: '商品', key: 'name' },
  { title: '价格', key: 'price', width: 100 },
  { title: '商户', key: 'merchant', width: 160 },
  { title: '分类', key: 'category_path', width: 'auto' },
  { title: '状态', key: 'status', width: 100 },
  { title: '操作', key: 'actions', width: 120, sortable: false },
]

const products = ref<Product[]>([])
const categoryOptions = ref<Category[]>([])
const loading = ref(false)
const search = ref('')
const statusFilter = ref<string | null>(null)
const categoryFilter = ref<string | null>(null)
const pagination = reactive({
  current_page: 1,
  per_page: 20,
  total_pages: 1,
  total_count: 0,
})

// 管理端筛选选项（只显示部分状态）
const statusOptions = [
  { title: '全部', value: null },
  { title: '待审核', value: 'pending_review' },
  { title: '已上架', value: 'active' },
  { title: '已封禁', value: 'banned' },
]

let searchTimeout: ReturnType<typeof setTimeout>
const debouncedSearch = () => {
  clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    pagination.current_page = 1
    fetchProducts()
  }, 300)
}

// 获取状态文本
const statusText = (status: string) => {
  const option = enumsStore.productStatuses.find(opt => opt.value === status)
  return option?.text || status
}

const fetchProducts = async () => {
  loading.value = true
  try {
    const response = await productApi.list({
      page: pagination.current_page,
      per_page: pagination.per_page,
      keyword: search.value || undefined,
      status: statusFilter.value || undefined,
      category_path: categoryFilter.value || undefined,
    })
    products.value = response.data.data.products
    Object.assign(pagination, response.data.meta.pagination)
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const fetchCategories = async () => {
  try {
    const response = await categoryApi.list({ active_only: 'true' } as never)
    categoryOptions.value = response.data.data.categories
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const filterByCategory = (path: string) => {
  categoryFilter.value = path
  fetchProducts()
}

const handleBan = async (product: Product) => {
  try {
    await productApi.ban(product.id)
    toast.success('封禁商品成功')
    fetchProducts()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleUnban = async (product: Product) => {
  try {
    await productApi.unban(product.id)
    toast.success('解禁商品成功')
    fetchProducts()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

onMounted(() => {
  fetchProducts()
  fetchCategories()
})
</script>
