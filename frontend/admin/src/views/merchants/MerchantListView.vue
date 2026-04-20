<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>商户管理</h1>
          <p>管理所有商户信息</p>
        </div>
        <v-btn color="primary" prepend-icon="mdi-plus" @click="openCreateDialog">
          新建商户
        </v-btn>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="search"
        placeholder="搜索商户名称、编码、联系人..."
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
        @update:model-value="fetchMerchants"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchMerchants">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="pagination.per_page"
      v-model:page="pagination.current_page"
      :headers="headers"
      :items="merchants"
      :items-length="pagination.total_count"
      :loading="loading"
      @update:options="fetchMerchants"
    >
      <template #item.name="{ item }">
        <router-link
          :to="{ name: 'merchant-detail', params: { id: item.id } }"
          class="text-primary font-weight-medium text-decoration-none"
        >
          {{ item.name }}
        </router-link>
      </template>

      <template #item.status="{ item }">
        <span :class="['status-badge', item.status]">
          {{ item.status === 'active' ? '正常' : '停用' }}
        </span>
      </template>

      <template #item.admins="{ item }">
        <template v-if="item.admins && item.admins.length > 0">
          <v-chip
            v-for="admin in item.admins"
            :key="admin.id"
            size="small"
            class="mr-1 cursor-pointer"
            @click="goToAdmin(admin)"
          >
            {{ admin.name }}
            <v-icon
              size="14"
              class="ml-1"
              @click.stop="confirmRemoveAdmin(item, admin)"
            >mdi-close-circle</v-icon>
          </v-chip>
          <v-btn
            icon
            size="x-small"
            variant="text"
            color="primary"
            @click="openAddAdminDialog(item)"
          >
            <v-icon size="16">mdi-plus</v-icon>
            <v-tooltip activator="parent" location="top">添加管理员</v-tooltip>
          </v-btn>
        </template>
        <v-btn
          v-else
          size="small"
          variant="outlined"
          color="primary"
          @click="openAddAdminDialog(item)"
        >
          <v-icon start size="16">mdi-plus</v-icon>
          添加管理员
        </v-btn>
      </template>

      <template #item.created_at="{ item }">
        {{ formatDate(item.created_at) }}
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex flex-nowrap">
          <v-btn
            icon
            variant="text"
            size="small"
            :to="{ name: 'merchant-detail', params: { id: item.id } }"
          >
            <v-icon>mdi-eye</v-icon>
            <v-tooltip activator="parent" location="top">查看详情</v-tooltip>
          </v-btn>
          <v-btn
            icon
            variant="text"
            size="small"
            @click="openEditDialog(item)"
          >
            <v-icon>mdi-pencil</v-icon>
            <v-tooltip activator="parent" location="top">编辑</v-tooltip>
          </v-btn>
          <v-btn
            icon
            variant="text"
            size="small"
            :color="item.status === 'active' ? 'warning' : 'success'"
            @click="handleToggleStatus(item)"
          >
            <v-icon>{{ item.status === 'active' ? 'mdi-pause' : 'mdi-play' }}</v-icon>
            <v-tooltip activator="parent" location="top">
              {{ item.status === 'active' ? '停用' : '启用' }}
            </v-tooltip>
          </v-btn>
          <v-btn
            icon
            variant="text"
            size="small"
            color="error"
            @click="confirmDelete(item)"
          >
            <v-icon>mdi-delete</v-icon>
            <v-tooltip activator="parent" location="top">删除</v-tooltip>
          </v-btn>
        </div>
      </template>
    </v-data-table-server>

    <!-- 新建/编辑对话框 -->
    <v-dialog v-model="dialog" max-width="600">
      <v-card>
        <v-card-title>
          {{ editingMerchant ? '编辑商户' : '新建商户' }}
        </v-card-title>
        <v-card-text>
          <v-form ref="formRef" autocomplete="off">
            <v-text-field
              v-model="form.name"
              label="商户名称"
              :rules="[v => !!v || '商户名称必填']"
              autocomplete="off"
              class="mb-2"
            />
            <v-text-field
              v-model="form.contact_name"
              label="联系人"
              autocomplete="off"
              class="mb-2"
            />
            <v-text-field
              v-model="form.contact_phone"
              label="联系电话"
              autocomplete="off"
              class="mb-2"
            />
            <v-text-field
              v-model="form.contact_email"
              label="联系邮箱"
              autocomplete="off"
              class="mb-2"
            />
            <v-textarea
              v-model="form.address"
              label="地址"
              rows="2"
              autocomplete="off"
              class="mb-2"
            />
            <v-textarea
              v-model="form.description"
              label="描述"
              rows="3"
              autocomplete="off"
            />
          </v-form>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="dialog = false">取消</v-btn>
          <v-btn color="primary" :loading="saving" @click="handleSave">
            保存
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 删除确认对话框 -->
    <v-dialog v-model="deleteDialog" max-width="400">
      <v-card>
        <v-card-title>确认删除</v-card-title>
        <v-card-text>
          确定要删除商户「{{ deletingMerchant?.name }}」吗？此操作不可撤销。
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="deleteDialog = false">取消</v-btn>
          <v-btn color="error" :loading="deleting" @click="handleDelete">
            删除
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 移除管理员确认对话框 -->
    <v-dialog v-model="removeAdminDialog" max-width="400">
      <v-card>
        <v-card-title>取消关联</v-card-title>
        <v-card-text>
          确定要取消管理员「{{ removingAdmin?.name }}」与商户「{{ removeAdminMerchant?.name }}」的关联吗？
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="removeAdminDialog = false">取消</v-btn>
          <v-btn color="warning" :loading="removingAdminLoading" @click="handleRemoveAdmin">
            确认取消
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 关联管理员对话框 -->
    <v-dialog v-model="addAdminDialog" max-width="500">
      <v-card>
        <v-card-title>关联管理员</v-card-title>
        <v-card-text>
          <p class="mb-4">为商户「{{ addAdminMerchant?.name }}」添加管理员</p>
          <v-autocomplete
            v-model="selectedUserIds"
            :items="availableUsers"
            item-title="name"
            item-value="id"
            label="选择管理员"
            multiple
            chips
            closable-chips
            autocomplete="off"
            :no-data-text="allMerchantUsers.length === 0 ? '暂无管理员' : '所有管理员已关联'"
          >
            <template #item="{ props, item }">
              <v-list-item v-bind="props">
                <template #subtitle>{{ item.raw.email }}</template>
              </v-list-item>
            </template>
          </v-autocomplete>
        </v-card-text>
        <v-card-actions>
          <v-btn variant="text" color="primary" @click="goToCreateAdmin(addAdminMerchant!)">
            <v-icon start size="16">mdi-plus</v-icon>
            新建管理员
          </v-btn>
          <v-spacer />
          <v-btn variant="text" @click="addAdminDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="addingAdmin" :disabled="selectedUserIds.length === 0" @click="handleAddAdmin">
            确认
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

  </div>
</template>

<script setup lang="ts">
import { ref, reactive, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { merchantApi, type Merchant, type CreateMerchantParams, type MerchantAdmin } from '@/api/merchants'
import { merchantUserApi, type MerchantUser } from '@/api/merchantUsers'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'

const route = useRoute()
const router = useRouter()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商户管理', disabled: true },
]

const headers = [
  { title: '编码', key: 'code', width: 120 },
  { title: '名称', key: 'name' },
  { title: '管理员', key: 'admins', sortable: false },
  { title: '联系人', key: 'contact_name' },
  { title: '状态', key: 'status', width: 100 },
  { title: '创建时间', key: 'created_at', width: 160 },
  { title: '操作', key: 'actions', width: 140, sortable: false },
]

const statusOptions = [
  { title: '正常', value: 'active' },
  { title: '停用', value: 'inactive' },
]

const merchants = ref<Merchant[]>([])
const loading = ref(false)
// 从 URL 参数初始化搜索关键字
const search = ref(route.query.keyword as string || '')
const statusFilter = ref<string | null>(null)
const pagination = reactive({
  current_page: 1,
  per_page: 20,
  total_pages: 1,
  total_count: 0,
})

// 对话框
const dialog = ref(false)
const formRef = ref()
const saving = ref(false)
const editingMerchant = ref<Merchant | null>(null)
const form = reactive<CreateMerchantParams>({
  name: '',
  contact_name: '',
  contact_phone: '',
  contact_email: '',
  address: '',
  description: '',
})

// 删除对话框
const deleteDialog = ref(false)
const deleting = ref(false)
const deletingMerchant = ref<Merchant | null>(null)

// 移除管理员对话框
const removeAdminDialog = ref(false)
const removingAdminLoading = ref(false)
const removeAdminMerchant = ref<Merchant | null>(null)
const removingAdmin = ref<MerchantAdmin | null>(null)

// 关联管理员对话框
const addAdminDialog = ref(false)
const addAdminMerchant = ref<Merchant | null>(null)
const allMerchantUsers = ref<MerchantUser[]>([])
const selectedUserIds = ref<number[]>([])
const addingAdmin = ref(false)

const availableUsers = computed(() => {
  if (!addAdminMerchant.value) return allMerchantUsers.value
  const existingIds = addAdminMerchant.value.admins.map(a => a.id)
  return allMerchantUsers.value.filter(u => !existingIds.includes(u.id))
})

const toast = useToastStore()

// 防抖搜索
let searchTimeout: ReturnType<typeof setTimeout>
const debouncedSearch = () => {
  clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    pagination.current_page = 1
    fetchMerchants()
  }, 300)
}

const fetchMerchants = async () => {
  loading.value = true
  try {
    const response = await merchantApi.list({
      page: pagination.current_page,
      per_page: pagination.per_page,
      keyword: search.value || undefined,
      status: statusFilter.value || undefined,
    })
    merchants.value = response.data.data.merchants
    Object.assign(pagination, response.data.meta.pagination)
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const fetchMerchantUsers = async () => {
  try {
    const response = await merchantUserApi.list({ per_page: 100 })
    allMerchantUsers.value = response.data.data.merchant_users
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const formatDate = (dateString: string) => {
  if (!dateString) return '-'
  return dateString.slice(0, 10).replace(/-/g, '/') + ' ' + dateString.slice(11, 16)
}

const goToCreateAdmin = (merchant: Merchant) => {
  addAdminDialog.value = false
  router.push({ name: 'merchant-users', query: { create: '1', merchant_id: merchant.id.toString() } })
}

const goToAdmin = (admin: { id: number; name: string }) => {
  router.push({ name: 'merchant-users', query: { keyword: admin.name } })
}

const openAddAdminDialog = async (merchant: Merchant) => {
  addAdminMerchant.value = merchant
  selectedUserIds.value = []
  await fetchMerchantUsers()
  addAdminDialog.value = true
}

const handleAddAdmin = async () => {
  if (!addAdminMerchant.value || selectedUserIds.value.length === 0) return

  addingAdmin.value = true
  try {
    await merchantApi.addAdmin(addAdminMerchant.value.id, selectedUserIds.value)
    addAdminDialog.value = false
    toast.success('关联管理员成功')
    fetchMerchants()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    addingAdmin.value = false
  }
}

const confirmRemoveAdmin = (merchant: Merchant, admin: MerchantAdmin) => {
  removeAdminMerchant.value = merchant
  removingAdmin.value = admin
  removeAdminDialog.value = true
}

const handleRemoveAdmin = async () => {
  if (!removeAdminMerchant.value || !removingAdmin.value) return

  removingAdminLoading.value = true
  try {
    await merchantUserApi.removeMerchant(removingAdmin.value.id, removeAdminMerchant.value.id)
    removeAdminDialog.value = false
    toast.success('取消关联成功')
    fetchMerchants()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    removingAdminLoading.value = false
  }
}

const openCreateDialog = () => {
  editingMerchant.value = null
  Object.assign(form, {
    name: '',
    contact_name: '',
    contact_phone: '',
    contact_email: '',
    address: '',
    description: '',
  })
  dialog.value = true
}

const openEditDialog = (merchant: Merchant) => {
  editingMerchant.value = merchant
  Object.assign(form, {
    name: merchant.name,
    contact_name: merchant.contact_name || '',
    contact_phone: merchant.contact_phone || '',
    contact_email: merchant.contact_email || '',
    address: merchant.address || '',
    description: merchant.description || '',
  })
  dialog.value = true
}

const handleSave = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  saving.value = true
  try {
    if (editingMerchant.value) {
      await merchantApi.update(editingMerchant.value.id, form)
      toast.success('更新商户成功')
    } else {
      await merchantApi.create(form)
      toast.success('创建商户成功')
    }
    dialog.value = false
    fetchMerchants()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    saving.value = false
  }
}

const handleToggleStatus = async (merchant: Merchant) => {
  try {
    await merchantApi.toggleStatus(merchant.id)
    toast.success('状态更新成功')
    fetchMerchants()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const confirmDelete = (merchant: Merchant) => {
  deletingMerchant.value = merchant
  deleteDialog.value = true
}

const handleDelete = async () => {
  if (!deletingMerchant.value) return

  deleting.value = true
  try {
    await merchantApi.delete(deletingMerchant.value.id)
    deleteDialog.value = false
    toast.success('删除商户成功')
    fetchMerchants()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    deleting.value = false
  }
}

onMounted(() => {
  // 表格的 @update:options 会自动触发 fetchMerchants
  // search 值已在初始化时从 URL 参数读取
})
</script>
