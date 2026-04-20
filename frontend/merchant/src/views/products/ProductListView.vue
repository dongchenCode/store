<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>商品管理</h1>
          <p>管理您的商品信息</p>
        </div>
        <v-btn color="primary" prepend-icon="mdi-plus" to="/products/new">
          添加商品
        </v-btn>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="search"
        placeholder="搜索商品名称"
        prepend-inner-icon="mdi-magnify"
        hide-details
        clearable
        autocomplete="off"
        variant="outlined"
        rounded="lg"
        style="max-width: 300px"
        @update:model-value="debouncedSearch"
      />
      <v-select
        v-model="statusFilter"
        :items="statusOptions"
        placeholder="状态筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 150px"
        @update:model-value="loadProducts"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="loadProducts">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
        v-model:items-per-page="perPage"
        v-model:page="page"
        :headers="headers"
        :items="products"
        :items-length="total"
        :loading="loading"
        @update:options="loadProducts"
      >
        <template #item.name="{ item }">
          <div class="d-flex align-center py-2">
            <div class="position-relative mr-3">
              <v-avatar size="40" rounded="lg">
                <v-img v-if="item.images?.length" :src="item.images[0]" />
                <v-icon v-else size="24">mdi-image-off</v-icon>
              </v-avatar>
            </div>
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

        <template #item.status="{ item }">
          <div>
            <div class="d-flex align-center gap-1">
              <span :class="['status-badge', item.status]">
                {{ getStatusLabel(item.status) }}
              </span>
              <v-tooltip
                v-if="item.reject_reason"
                location="top"
                max-width="300"
              >
                <template #activator="{ props }">
                  <v-icon
                    v-bind="props"
                    size="16"
                    color="error"
                  >
                    mdi-alert-circle
                  </v-icon>
                </template>
                <div class="text-caption">
                  <div class="font-weight-bold mb-1">拒绝原因：</div>
                  <div>{{ item.reject_reason }}</div>
                </div>
              </v-tooltip>
            </div>
          </div>
        </template>

        <template #item.actions="{ item }">
          <div class="d-flex flex-nowrap">
            <v-btn
              icon
              size="small"
              variant="text"
              :to="`/products/${item.id}`"
            >
              <v-icon size="18">mdi-eye</v-icon>
              <v-tooltip activator="parent" location="top">预览</v-tooltip>
            </v-btn>

            <v-btn
              icon
              size="small"
              variant="text"
              :to="`/products/${item.id}/edit`"
            >
              <v-icon size="18">mdi-pencil</v-icon>
              <v-tooltip activator="parent" location="top">编辑</v-tooltip>
            </v-btn>

            <v-btn
              v-if="item.status === 'draft'"
              icon
              size="small"
              variant="text"
              color="success"
              @click="handleSubmitReview(item)"
            >
              <v-icon size="18">mdi-send</v-icon>
              <v-tooltip activator="parent" location="top">提审</v-tooltip>
            </v-btn>

            <v-btn
              v-if="item.status === 'pending_review'"
              icon
              size="small"
              variant="text"
              color="warning"
              @click="handleWithdrawReview(item)"
            >
              <v-icon size="18">mdi-undo</v-icon>
              <v-tooltip activator="parent" location="top">撤回</v-tooltip>
            </v-btn>

            <v-btn
              v-if="item.status === 'active'"
              icon
              size="small"
              variant="text"
              color="warning"
              @click="handleUnpublish(item)"
            >
              <v-icon size="18">mdi-download</v-icon>
              <v-tooltip activator="parent" location="top">下架</v-tooltip>
            </v-btn>

            <v-btn
              icon
              size="small"
              variant="text"
              color="error"
              @click="confirmDelete(item)"
            >
              <v-icon size="18">mdi-delete</v-icon>
              <v-tooltip activator="parent" location="top">删除</v-tooltip>
            </v-btn>
          </div>
        </template>
      </v-data-table-server>

    <!-- 删除确认对话框 -->
    <v-dialog v-model="deleteDialog" max-width="400">
      <v-card>
        <v-card-title>确认删除</v-card-title>
        <v-card-text>
          确定要删除商品「{{ deleteTarget?.name }}」吗？此操作不可恢复。
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="deleteDialog = false">取消</v-btn>
          <v-btn color="error" @click="handleDelete">删除</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { productApi, type Product } from '@/api/products'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'
import { useEnumsStore } from '@/stores/enums'

const toast = useToastStore()
const enumsStore = useEnumsStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商品管理', disabled: true },
]

const products = ref<Product[]>([])
const loading = ref(false)
const page = ref(1)
const perPage = ref(10)
const total = ref(0)
const search = ref('')
const statusFilter = ref<string | null>(null)

const deleteDialog = ref(false)
const deleteTarget = ref<Product | null>(null)

const headers = [
  { title: '商品', key: 'name', sortable: false },
  { title: '价格', key: 'price', sortable: false, width: '120px' },
  { title: '库存', key: 'stock', sortable: false, width: '80px' },
  { title: '销量', key: 'sales_count', sortable: false, width: '80px' },
  { title: '状态', key: 'status', sortable: false, width: '100px' },
  { title: '操作', key: 'actions', sortable: false, width: '160px' },
]

// 从 store 获取状态选项，并添加“全部”选项
const statusOptions = computed(() => [
  { title: '全部', value: null },
  ...enumsStore.productStatusOptions
])

// 获取状态标签文本
const getStatusLabel = (status: string) => {
  const option = enumsStore.productStatuses.find(opt => opt.value === status)
  return option?.text || status
}

let searchTimeout: ReturnType<typeof setTimeout> | null = null
const debouncedSearch = () => {
  if (searchTimeout) clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    page.value = 1
    loadProducts()
  }, 300)
}

const loadProducts = async () => {
  loading.value = true
  try {
    const response = await productApi.list({
      page: page.value,
      per_page: perPage.value,
      keyword: search.value || undefined,
      status: statusFilter.value || undefined,
    })
    products.value = response.data.data.products
    total.value = response.data.meta.pagination.total_count
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const handleSubmitReview = async (product: Product) => {
  try {
    await productApi.submitReview(product.id)
    toast.success('商品已提交审核')
    loadProducts()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleWithdrawReview = async (product: Product) => {
  try {
    await productApi.withdrawReview(product.id)
    toast.success('已撤回审核')
    loadProducts()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleUnpublish = async (product: Product) => {
  try {
    await productApi.unpublish(product.id)
    toast.success('商品已下架')
    loadProducts()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const confirmDelete = (product: Product) => {
  deleteTarget.value = product
  deleteDialog.value = true
}

const handleDelete = async () => {
  if (!deleteTarget.value) return

  try {
    await productApi.delete(deleteTarget.value.id)
    toast.success('商品已删除')
    deleteDialog.value = false
    loadProducts()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

onMounted(() => {
  loadProducts()
})
</script>
