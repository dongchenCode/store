<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>轮播图管理</h1>
          <p>管理小程序首页轮播图</p>
        </div>
        <v-btn color="primary" prepend-icon="mdi-plus" :to="{ name: 'banner-new' }">
          新增轮播图
        </v-btn>
      </div>
    </div>

    <div class="search-bar">
      <v-select
        v-model="platformFilter"
        :items="platformOptions"
        placeholder="平台筛选"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
        @update:model-value="fetchBanners"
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
        @update:model-value="fetchBanners"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchBanners">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="pagination.per_page"
      v-model:page="pagination.current_page"
      :headers="headers"
      :items="banners"
      :items-length="pagination.total_count"
      :loading="loading"
      @update:options="fetchBanners"
    >
      <template #item.image="{ item }">
        <v-img
          v-if="item.image_url"
          :src="item.image_url"
          width="120"
          height="60"
          cover
          class="rounded my-2"
        />
        <div v-else class="placeholder-image rounded d-flex align-center justify-center my-2" style="width: 120px; height: 60px; background: #f5f5f5;">
          <v-icon size="24" color="grey-lighten-1">mdi-image</v-icon>
        </div>
      </template>

      <template #item.title="{ item }">
        <div>
          <div class="font-weight-medium">{{ item.title }}</div>
          <div class="text-caption text-grey" v-if="item.link_url">
            {{ item.link_url.length > 40 ? item.link_url.slice(0, 40) + '...' : item.link_url }}
          </div>
        </div>
      </template>

      <template #item.platform="{ item }">
        <v-chip size="small" :color="getPlatformColor(item.platform)">
          {{ item.platform_name }}
        </v-chip>
      </template>

      <template #item.status="{ item }">
        <v-switch
          :model-value="item.status === 'active'"
          color="success"
          hide-details
          density="compact"
          :loading="updatingStatus === item.id"
          @update:model-value="toggleStatus(item)"
        />
      </template>

      <template #item.time_range="{ item }">
        <div v-if="item.start_at || item.end_at" class="text-caption">
          <div v-if="item.start_at">开始: {{ formatDate(item.start_at) }}</div>
          <div v-if="item.end_at">结束: {{ formatDate(item.end_at) }}</div>
        </div>
        <span v-else class="text-grey">-</span>
      </template>

      <template #item.actions="{ item }">
        <v-btn
          icon="mdi-pencil"
          variant="text"
          size="small"
          :to="{ name: 'banner-edit', params: { id: item.id } }"
        >
          <v-icon>mdi-pencil</v-icon>
          <v-tooltip activator="parent" location="top">编辑</v-tooltip>
        </v-btn>
        <v-btn
          icon="mdi-delete"
          variant="text"
          size="small"
          color="error"
          @click="confirmDelete(item)"
        >
          <v-icon>mdi-delete</v-icon>
          <v-tooltip activator="parent" location="top">删除</v-tooltip>
        </v-btn>
      </template>
    </v-data-table-server>

    <!-- 删除确认对话框 -->
    <v-dialog v-model="deleteDialog" max-width="400">
      <v-card>
        <v-card-title>确认删除</v-card-title>
        <v-card-text>
          确定要删除轮播图「{{ bannerToDelete?.title }}」吗？此操作不可恢复。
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
import { ref, onMounted } from 'vue'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { getBanners, updateBannerStatus, deleteBanner, type Banner } from '@/api/banners'
import dayjs from 'dayjs'

const toast = useToastStore()

const breadcrumbs = [
  { title: '首页', to: { name: 'dashboard' } },
  { title: '轮播图管理', disabled: true },
]

const headers = [
  { title: '图片', key: 'image', sortable: false, width: 140 },
  { title: '标题', key: 'title', sortable: false },
  { title: '平台', key: 'platform', sortable: false, width: 100 },
  { title: '排序', key: 'sort_order', sortable: false, width: 80 },
  { title: '状态', key: 'status', sortable: false, width: 100 },
  { title: '有效期', key: 'time_range', sortable: false, width: 160 },
  { title: '操作', key: 'actions', sortable: false, width: 120, align: 'center' as const },
]

const platformOptions = [
  { title: '全部平台', value: 'all' },
  { title: '小程序', value: 'miniprogram' },
  { title: 'H5', value: 'h5' },
  { title: 'APP', value: 'app' },
]

const statusOptions = [
  { title: '已启用', value: 'active' },
  { title: '已禁用', value: 'inactive' },
]

const loading = ref(false)
const banners = ref<Banner[]>([])
const platformFilter = ref<string | null>(null)
const statusFilter = ref<string | null>(null)
const pagination = ref({
  current_page: 1,
  per_page: 10,
  total_count: 0,
  total_pages: 0,
})

const updatingStatus = ref<number | null>(null)
const deleteDialog = ref(false)
const bannerToDelete = ref<Banner | null>(null)
const deleting = ref(false)

const fetchBanners = async () => {
  loading.value = true
  try {
    const params: Record<string, any> = {
      page: pagination.value.current_page,
      per_page: pagination.value.per_page,
    }
    if (platformFilter.value) params.platform = platformFilter.value
    if (statusFilter.value) params.status = statusFilter.value

    const { data } = await getBanners(params)
    if (data.success) {
      banners.value = data.data.banners
      pagination.value = { ...pagination.value, ...data.meta.pagination }
    }
  } catch (e: any) {
    toast.error(e.response?.data?.message || '加载失败')
  } finally {
    loading.value = false
  }
}

const toggleStatus = async (banner: Banner) => {
  updatingStatus.value = banner.id
  try {
    const newStatus = banner.status === 'active' ? 'inactive' : 'active'
    const { data } = await updateBannerStatus(banner.id, newStatus)
    if (data.success) {
      banner.status = newStatus
      toast.success(newStatus === 'active' ? '已启用' : '已禁用')
    }
  } catch (e: any) {
    toast.error(e.response?.data?.message || '操作失败')
  } finally {
    updatingStatus.value = null
  }
}

const confirmDelete = (banner: Banner) => {
  bannerToDelete.value = banner
  deleteDialog.value = true
}

const handleDelete = async () => {
  if (!bannerToDelete.value) return
  deleting.value = true
  try {
    const { data } = await deleteBanner(bannerToDelete.value.id)
    if (data.success) {
      toast.success('删除成功')
      deleteDialog.value = false
      fetchBanners()
    }
  } catch (e: any) {
    toast.error(e.response?.data?.message || '删除失败')
  } finally {
    deleting.value = false
  }
}

const getPlatformColor = (platform: string) => {
  const colors: Record<string, string> = {
    all: 'blue',
    miniprogram: 'green',
    h5: 'orange',
    app: 'purple',
  }
  return colors[platform] || 'grey'
}

const formatDate = (date: string) => {
  return dayjs(date).format('YYYY-MM-DD HH:mm')
}

onMounted(() => {
  fetchBanners()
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
  font-size: 24px;
  font-weight: 600;
  margin-bottom: 4px;
}

.page-header p {
  color: #666;
  margin: 0;
}

.search-bar {
  display: flex;
  gap: 12px;
  margin-bottom: 16px;
  align-items: center;
}
</style>
