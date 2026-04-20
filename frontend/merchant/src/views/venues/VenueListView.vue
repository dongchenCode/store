<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>会场管理</h1>
          <p>管理商品会场和关联商品</p>
        </div>
        <v-btn color="primary" prepend-icon="mdi-plus" :to="{ name: 'venue-new' }">
          新建会场
        </v-btn>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="search"
        placeholder="搜索会场名称..."
        prepend-inner-icon="mdi-magnify"
        hide-details
        clearable
        autocomplete="off"
        variant="outlined"
        rounded="lg"
        style="max-width: 280px"
        @update:model-value="debouncedSearch"
      />
      <v-select
        v-model="sectionFilter"
        :items="sectionOptions"
        item-title="label"
        item-value="value"
        placeholder="板块筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
        @update:model-value="fetchVenues"
      />
      <v-select
        v-model="statusFilter"
        :items="statusOptions"
        placeholder="状态筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 120px"
        @update:model-value="fetchVenues"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchVenues">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="pagination.per_page"
      v-model:page="pagination.current_page"
      :headers="headers"
      :items="venues"
      :items-length="pagination.total_count"
      :loading="loading"
      @update:options="fetchVenues"
    >
      <template #item.cover_image="{ item }">
        <v-img
          v-if="item.cover_images && item.cover_images.length > 0"
          :src="item.cover_images[0]"
          width="60"
          height="60"
          cover
          class="rounded"
        />
        <div v-else class="placeholder-image rounded d-flex align-center justify-center" style="width: 60px; height: 60px; background: #f5f5f5;">
          <v-icon size="24" color="grey-lighten-1">mdi-image</v-icon>
        </div>
      </template>

      <template #item.name="{ item }">
        <router-link
          :to="{ name: 'venue-edit', params: { id: item.id } }"
          class="text-primary font-weight-medium text-decoration-none"
        >
          {{ item.name }}
        </router-link>
      </template>

      <template #item.section="{ item }">
        <v-chip size="small" variant="outlined">
          {{ item.section_name }}
        </v-chip>
      </template>

      <template #item.discount="{ item }">
        <v-chip
          v-if="item.discount_active"
          color="error"
          size="small"
          variant="tonal"
        >
          {{ item.discount_description }}
        </v-chip>
        <v-chip
          v-else-if="item.discount_enabled"
          color="grey"
          size="small"
          variant="outlined"
        >
          {{ item.discount_description || '未配置' }}（未生效）
        </v-chip>
        <span v-else class="text-grey">-</span>
      </template>

      <template #item.status="{ item }">
        <v-chip
          :color="item.status === 'active' ? 'success' : 'grey'"
          size="small"
          variant="tonal"
          style="cursor: pointer;"
          :loading="togglingStatus === item.id"
          @click="toggleStatus(item)"
        >
          {{ item.status === 'active' ? '已启用' : '未启用' }}
        </v-chip>
      </template>

      <template #item.products_count="{ item }">
        <span class="font-weight-medium">{{ item.products_count }}</span>
      </template>

      <template #item.created_at="{ item }">
        {{ formatDate(item.created_at) }}
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex ga-1">
          <v-btn
            icon="mdi-pencil"
            size="small"
            variant="text"
            :to="{ name: 'venue-edit', params: { id: item.id } }"
          >
            <v-icon>mdi-pencil</v-icon>
            <v-tooltip activator="parent" location="top">编辑</v-tooltip>
          </v-btn>
          <v-btn
            icon="mdi-package-variant"
            size="small"
            variant="text"
            color="primary"
            :to="{ name: 'venue-products', params: { id: item.id } }"
          >
            <v-icon>mdi-package-variant</v-icon>
            <v-tooltip activator="parent" location="top">管理商品</v-tooltip>
          </v-btn>
          <v-btn
            icon="mdi-delete"
            size="small"
            variant="text"
            color="error"
            @click="confirmDelete(item)"
          >
            <v-icon>mdi-delete</v-icon>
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
          确定要删除会场「{{ deleteTarget?.name }}」吗？此操作不可恢复。
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="deleteDialog = false">取消</v-btn>
          <v-btn color="error" :loading="deleting" @click="handleDelete">删除</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import { debounce } from 'lodash-es'
import venuesApi, { type Venue, type Section } from '@/api/venues'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'

const toast = useToastStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '会场管理', disabled: true }
]

const loading = ref(false)
const venues = ref<Venue[]>([])
const search = ref('')
const sectionFilter = ref<string | null>(null)
const statusFilter = ref<string | null>(null)
const sectionOptions = ref<Section[]>([])

const pagination = reactive({
  current_page: 1,
  per_page: 20,
  total_count: 0,
  total_pages: 0
})

const headers = [
  { title: '封面', key: 'cover_image', sortable: false, width: 80 },
  { title: '会场名称', key: 'name', sortable: false },
  { title: '标题', key: 'title', sortable: false },
  { title: '板块', key: 'section', sortable: false },
  { title: '折扣', key: 'discount', sortable: false },
  { title: '状态', key: 'status', sortable: false },
  { title: '商品数', key: 'products_count', sortable: false, align: 'center' },
  { title: '创建时间', key: 'created_at', sortable: false },
  { title: '操作', key: 'actions', sortable: false, width: 160 }
] as const

const statusOptions = [
  { title: '已启用', value: 'active' },
  { title: '未启用', value: 'inactive' }
]

// 删除相关
const deleteDialog = ref(false)
const deleteTarget = ref<Venue | null>(null)
const deleting = ref(false)

const fetchVenues = async () => {
  loading.value = true
  try {
    const { data } = await venuesApi.list({
      page: pagination.current_page,
      per_page: pagination.per_page,
      q: search.value || undefined,
      section: sectionFilter.value || undefined,
      status: statusFilter.value || undefined
    })
    venues.value = data.data.venues
    Object.assign(pagination, data.meta.pagination)
  } finally {
    loading.value = false
  }
}

const fetchSections = async () => {
  try {
    const { data } = await venuesApi.getSections()
    sectionOptions.value = data.data.sections
  } catch {
    // 静默处理
  }
}

const debouncedSearch = debounce(() => {
  pagination.current_page = 1
  fetchVenues()
}, 300)

const confirmDelete = (venue: Venue) => {
  deleteTarget.value = venue
  deleteDialog.value = true
}

const handleDelete = async () => {
  if (!deleteTarget.value) return
  deleting.value = true
  try {
    await venuesApi.delete(deleteTarget.value.id)
    toast.success('会场已删除')
    deleteDialog.value = false
    fetchVenues()
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    deleting.value = false
  }
}

// 切换会场状态
const togglingStatus = ref<string | null>(null)
const toggleStatus = async (venue: Venue) => {
  togglingStatus.value = venue.id
  const newStatus = venue.status === 'active' ? 'inactive' : 'active'
  try {
    await venuesApi.update(venue.id, { ...venue, status: newStatus })
    venue.status = newStatus
    toast.success(newStatus === 'active' ? '会场已启用' : '会场已禁用')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    togglingStatus.value = null
  }
}

const formatDate = (date: string) => {
  return new Date(date).toLocaleString('zh-CN', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit'
  })
}

onMounted(() => {
  fetchVenues()
  fetchSections()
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
  margin: 0 0 4px 0;
  font-size: 24px;
  font-weight: 500;
}

.page-header p {
  margin: 0;
  color: rgba(0, 0, 0, 0.6);
}

.search-bar {
  display: flex;
  gap: 12px;
  align-items: center;
  margin-bottom: 16px;
}
</style>
