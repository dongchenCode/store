<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>商户管理员</h1>
          <p>管理所有商户管理员</p>
        </div>
        <v-btn color="primary" prepend-icon="mdi-plus" @click="openCreateDialog()">
          新建管理员
        </v-btn>
      </div>
    </div>

    <div class="search-bar">
      <v-text-field
        v-model="search"
        placeholder="搜索姓名、邮箱、手机号..."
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
        @update:model-value="fetchUsers"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="fetchUsers">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <v-data-table-server
      v-model:items-per-page="pagination.per_page"
      v-model:page="pagination.current_page"
      :headers="headers"
      :items="users"
      :items-length="pagination.total_count"
      :loading="loading"
      @update:options="fetchUsers"
    >
      <template #item.name="{ item }">
        <div class="py-1">
          <div class="d-flex align-center">
            <span class="font-weight-medium">{{ item.name }}</span>
            <v-chip v-if="item.trusted" size="x-small" color="success" variant="flat" class="ml-2">可信任</v-chip>
          </div>
          <div class="text-caption text-grey">{{ item.email }}</div>
          <div class="text-caption text-grey">{{ item.phone || '-' }}</div>
        </div>
      </template>

      <template #item.merchants="{ item }">
        <div class="d-flex flex-wrap align-center" style="gap: 4px; max-width: 280px;">
          <!-- 显示前2个商户 -->
          <v-chip
            v-for="merchant in item.merchants.slice(0, 2)"
            :key="merchant.id"
            size="small"
            class="cursor-pointer"
            :color="merchant.is_primary ? 'primary' : undefined"
            :variant="merchant.is_primary ? 'flat' : 'tonal'"
            @click="goToMerchant(merchant)"
          >
            {{ merchant.name }}
            <v-icon
              v-if="merchant.is_primary"
              size="12"
              class="ml-1"
            >mdi-star</v-icon>
            <v-icon
              v-else
              size="12"
              class="ml-1"
              @click.stop="handleSetPrimary(item, merchant)"
            >
              mdi-star-outline
              <v-tooltip activator="parent" location="top">设为主商户</v-tooltip>
            </v-icon>
            <v-icon
              size="14"
              class="ml-1"
              @click.stop="confirmRemoveMerchant(item, merchant)"
            >mdi-close-circle</v-icon>
          </v-chip>
          <!-- 超出部分显示 +N -->
          <v-menu v-if="item.merchants.length > 2" location="bottom">
            <template #activator="{ props }">
              <v-chip
                v-bind="props"
                size="small"
                variant="outlined"
                class="cursor-pointer"
              >
                +{{ item.merchants.length - 2 }}
              </v-chip>
            </template>
            <v-list density="compact" max-height="300">
              <v-list-item
                v-for="merchant in item.merchants.slice(2)"
                :key="merchant.id"
                :title="merchant.name"
                @click="goToMerchant(merchant)"
              >
                <template #prepend>
                  <v-icon v-if="merchant.is_primary" size="16" color="primary">mdi-star</v-icon>
                  <v-icon v-else size="16" @click.stop="handleSetPrimary(item, merchant)">mdi-star-outline</v-icon>
                </template>
                <template #append>
                  <v-icon size="16" color="error" @click.stop="confirmRemoveMerchant(item, merchant)">mdi-close-circle</v-icon>
                </template>
              </v-list-item>
            </v-list>
          </v-menu>
        </div>
        <span v-if="!item.merchants.length" class="text-grey">无</span>
      </template>

      <template #item.status="{ item }">
        <span :class="['status-badge', item.status]">
          {{ item.status === 'active' ? '正常' : '停用' }}
        </span>
      </template>

      <template #item.last_sign_in_at="{ item }">
        {{ item.last_sign_in_at ? formatDate(item.last_sign_in_at) : '-' }}
      </template>

      <template #item.actions="{ item }">
        <div class="d-flex flex-nowrap">
          <v-btn icon variant="text" size="small" @click="openEditDialog(item)">
            <v-icon>mdi-pencil</v-icon>
            <v-tooltip activator="parent" location="top">编辑</v-tooltip>
          </v-btn>
          <v-btn icon variant="text" size="small" color="primary" @click="openAddMerchantDialog(item)">
            <v-icon>mdi-store-plus</v-icon>
            <v-tooltip activator="parent" location="top">关联商户</v-tooltip>
          </v-btn>
          <v-btn
            icon
            variant="text"
            size="small"
            :color="item.status === 'active' ? 'warning' : 'success'"
            @click="handleToggleStatus(item)"
          >
            <v-icon>{{ item.status === 'active' ? 'mdi-pause' : 'mdi-play' }}</v-icon>
            <v-tooltip activator="parent" location="top">{{ item.status === 'active' ? '停用' : '启用' }}</v-tooltip>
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
          {{ editingUser ? '编辑用户' : '新建用户' }}
        </v-card-title>
        <v-card-text>
          <v-form ref="formRef" autocomplete="off">
            <v-text-field
              v-model="form.name"
              label="姓名"
              :rules="[v => !!v || '姓名必填']"
              autocomplete="off"
              class="mb-2"
            />
            <v-text-field
              v-model="form.email"
              label="邮箱"
              type="email"
              :rules="[v => !!v || '邮箱必填']"
              :disabled="!!editingUser"
              autocomplete="off"
              class="mb-2"
            />
            <v-text-field
              v-model="form.phone"
              label="手机号"
              autocomplete="off"
              class="mb-2"
            />
            <v-text-field
              v-model="form.password"
              label="密码"
              type="password"
              :hint="editingUser ? '留空则不修改密码' : ''"
              :rules="editingUser ? [] : [v => !!v || '密码必填']"
              autocomplete="off"
              class="mb-2"
            />
            <v-autocomplete
              v-model="form.merchant_ids"
              :items="allMerchants"
              item-title="name"
              item-value="id"
              label="关联商户"
              multiple
              chips
              closable-chips
              autocomplete="off"
            />
            <v-switch
              v-model="form.trusted"
              label="可信任管理员"
              hint="可信任管理员提审商品时自动审核通过"
              persistent-hint
              color="primary"
              class="mt-2"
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

    <!-- 关联商户对话框 -->
    <v-dialog v-model="addMerchantDialog" max-width="500">
      <v-card>
        <v-card-title>关联商户</v-card-title>
        <v-card-text>
          <p class="mb-4">为「{{ addMerchantUser?.name }}」添加关联商户</p>
          <v-autocomplete
            v-model="selectedMerchantIds"
            :items="availableMerchants"
            item-title="name"
            item-value="id"
            label="选择商户"
            multiple
            chips
            closable-chips
            autocomplete="off"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="addMerchantDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="addingMerchant" @click="handleAddMerchant">
            确认
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 删除确认对话框 -->
    <v-dialog v-model="deleteDialog" max-width="400">
      <v-card>
        <v-card-title>确认删除</v-card-title>
        <v-card-text>
          确定要删除用户「{{ deletingUser?.name }}」吗？此操作不可撤销。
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

    <!-- 取消关联商户确认对话框 -->
    <v-dialog v-model="removeMerchantDialog" max-width="400">
      <v-card>
        <v-card-title>取消关联</v-card-title>
        <v-card-text>
          确定要取消「{{ removeMerchantUser?.name }}」与商户「{{ removingMerchant?.name }}」的关联吗？
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="removeMerchantDialog = false">取消</v-btn>
          <v-btn color="warning" :loading="removingMerchantLoading" @click="handleRemoveMerchant">
            确认取消
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { merchantUserApi, type MerchantUser } from '@/api/merchantUsers'
import { merchantApi, type Merchant } from '@/api/merchants'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商户管理员', disabled: true },
]

const headers = [
  { title: '用户信息', key: 'name', width: 200 },
  { title: '关联商户', key: 'merchants', sortable: false },
  { title: '状态', key: 'status', width: 100 },
  { title: '最后登录', key: 'last_sign_in_at', width: 160 },
  { title: '操作', key: 'actions', width: 140, sortable: false },
]

const statusOptions = [
  { title: '正常', value: 'active' },
  { title: '停用', value: 'inactive' },
]

const users = ref<MerchantUser[]>([])
const allMerchants = ref<Merchant[]>([])
const loading = ref(false)
const search = ref('')
const statusFilter = ref<string | null>(null)
const pagination = reactive({
  current_page: 1,
  per_page: 20,
  total_pages: 1,
  total_count: 0,
})

const dialog = ref(false)
const formRef = ref()
const saving = ref(false)
const editingUser = ref<MerchantUser | null>(null)
const form = reactive({
  name: '',
  email: '',
  phone: '',
  password: '',
  merchant_ids: [] as number[],
  trusted: false,
})

const deleteDialog = ref(false)
const deleting = ref(false)
const deletingUser = ref<MerchantUser | null>(null)

// 关联商户对话框
const addMerchantDialog = ref(false)
const addMerchantUser = ref<MerchantUser | null>(null)
const selectedMerchantIds = ref<number[]>([])
const addingMerchant = ref(false)

// 取消关联商户对话框
const removeMerchantDialog = ref(false)
const removeMerchantUser = ref<MerchantUser | null>(null)
const removingMerchant = ref<{ id: number; name: string } | null>(null)
const removingMerchantLoading = ref(false)

const availableMerchants = computed(() => {
  if (!addMerchantUser.value) return allMerchants.value
  const existingIds = addMerchantUser.value.merchants.map(m => m.id)
  return allMerchants.value.filter(m => !existingIds.includes(m.id))
})

let searchTimeout: ReturnType<typeof setTimeout>
const debouncedSearch = () => {
  clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    pagination.current_page = 1
    fetchUsers()
  }, 300)
}

const fetchUsers = async () => {
  loading.value = true
  try {
    const response = await merchantUserApi.list({
      page: pagination.current_page,
      per_page: pagination.per_page,
      keyword: search.value || undefined,
      status: statusFilter.value || undefined,
    })
    users.value = response.data.data.merchant_users
    Object.assign(pagination, response.data.meta.pagination)
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const fetchMerchants = async () => {
  try {
    const response = await merchantApi.list({ per_page: 100 })
    allMerchants.value = response.data.data.merchants
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const goToMerchant = (merchant: { id: number; name: string }) => {
  router.push({ name: 'merchants', query: { keyword: merchant.name } })
}

const handleSetPrimary = async (user: MerchantUser, merchant: { id: number; name: string }) => {
  try {
    await merchantUserApi.setPrimaryMerchant(user.id, merchant.id)
    toast.success('设置主商户成功')
    fetchUsers()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const formatDate = (dateString: string) => {
  if (!dateString) return '-'
  return dateString.slice(0, 10).replace(/-/g, '/') + ' ' + dateString.slice(11, 16)
}

const openCreateDialog = (merchantId?: number) => {
  editingUser.value = null
  Object.assign(form, {
    name: '',
    email: '',
    phone: '',
    password: '',
    merchant_ids: merchantId ? [merchantId] : [],
    trusted: false,
  })
  dialog.value = true
}

const openEditDialog = (user: MerchantUser) => {
  editingUser.value = user
  Object.assign(form, {
    name: user.name,
    email: user.email,
    phone: user.phone || '',
    password: '',
    merchant_ids: user.merchants.map(m => m.id),
    trusted: user.trusted,
  })
  dialog.value = true
}

const handleSave = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  saving.value = true
  try {
    const data = {
      name: form.name,
      email: form.email,
      phone: form.phone || undefined,
      password: form.password || undefined,
      merchant_ids: form.merchant_ids,
      trusted: form.trusted,
    }

    if (editingUser.value) {
      await merchantUserApi.update(editingUser.value.id, data)
      toast.success('更新用户成功')
    } else {
      await merchantUserApi.create(data)
      toast.success('创建用户成功')
    }
    dialog.value = false
    fetchUsers()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    saving.value = false
  }
}

const handleToggleStatus = async (user: MerchantUser) => {
  try {
    await merchantUserApi.toggleStatus(user.id)
    toast.success('状态更新成功')
    fetchUsers()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const confirmDelete = (user: MerchantUser) => {
  deletingUser.value = user
  deleteDialog.value = true
}

const handleDelete = async () => {
  if (!deletingUser.value) return

  deleting.value = true
  try {
    await merchantUserApi.delete(deletingUser.value.id)
    deleteDialog.value = false
    toast.success('删除用户成功')
    fetchUsers()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    deleting.value = false
  }
}

const openAddMerchantDialog = (user: MerchantUser) => {
  addMerchantUser.value = user
  selectedMerchantIds.value = []
  addMerchantDialog.value = true
}

const handleAddMerchant = async () => {
  if (!addMerchantUser.value || selectedMerchantIds.value.length === 0) return

  addingMerchant.value = true
  try {
    // 合并现有商户和新选择的商户
    const existingIds = addMerchantUser.value.merchants.map(m => m.id)
    const newMerchantIds = [...existingIds, ...selectedMerchantIds.value]

    await merchantUserApi.update(addMerchantUser.value.id, {
      merchant_ids: newMerchantIds,
    })
    addMerchantDialog.value = false
    toast.success('关联商户成功')
    fetchUsers()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    addingMerchant.value = false
  }
}

const confirmRemoveMerchant = (user: MerchantUser, merchant: { id: number; name: string }) => {
  removeMerchantUser.value = user
  removingMerchant.value = merchant
  removeMerchantDialog.value = true
}

const handleRemoveMerchant = async () => {
  if (!removeMerchantUser.value || !removingMerchant.value) return

  removingMerchantLoading.value = true
  try {
    await merchantUserApi.removeMerchant(removeMerchantUser.value.id, removingMerchant.value.id)
    removeMerchantDialog.value = false
    toast.success('取消关联成功')
    fetchUsers()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    removingMerchantLoading.value = false
  }
}

onMounted(async () => {
  // 从 URL 参数读取搜索关键字
  if (route.query.keyword) {
    search.value = route.query.keyword as string
  }

  await fetchMerchants()
  await fetchUsers()

  // 如果从URL参数带了create和merchant_id，自动打开创建对话框
  if (route.query.create === '1') {
    const merchantId = route.query.merchant_id ? Number(route.query.merchant_id) : undefined
    openCreateDialog(merchantId)
  }
})
</script>
