<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>客服配置</h1>
          <p>管理在线客服链接，H5 端用户点击客服按钮时会随机跳转到其中一个链接</p>
        </div>
        <v-btn color="primary" prepend-icon="mdi-plus" @click="openDialog()">
          添加客服链接
        </v-btn>
      </div>
    </div>

    <v-data-table
      :headers="headers"
      :items="links"
      :loading="loading"
      item-key="id"
      hover
    >
      <template #item.name="{ item }">
        <div class="font-weight-medium">{{ item.name }}</div>
      </template>

      <template #item.url="{ item }">
        <div class="url-cell">
          <span class="text-truncate" :title="item.url">{{ item.url }}</span>
          <v-btn
            icon="mdi-open-in-new"
            size="x-small"
            variant="text"
            :href="item.url"
            target="_blank"
          >
            <v-icon size="16">mdi-open-in-new</v-icon>
            <v-tooltip activator="parent" location="top">在新窗口打开</v-tooltip>
          </v-btn>
        </div>
      </template>

      <template #item.status="{ item }">
        <v-chip
          :color="item.status === 'active' ? 'success' : 'grey'"
          size="small"
          variant="tonal"
        >
          {{ item.status === 'active' ? '启用' : '禁用' }}
        </v-chip>
      </template>

      <template #item.created_at="{ item }">
        <span class="text-caption">{{ formatDate(item.created_at) }}</span>
      </template>

      <template #item.actions="{ item }">
        <v-btn
          icon="mdi-pencil"
          size="small"
          variant="text"
          @click="openDialog(item)"
        >
          <v-icon size="18">mdi-pencil</v-icon>
          <v-tooltip activator="parent" location="top">编辑</v-tooltip>
        </v-btn>
        <v-btn
          icon="mdi-delete"
          size="small"
          variant="text"
          color="error"
          @click="confirmDelete(item)"
        >
          <v-icon size="18">mdi-delete</v-icon>
          <v-tooltip activator="parent" location="top">删除</v-tooltip>
        </v-btn>
      </template>

      <template #no-data>
        <div class="text-center py-8">
          <v-icon size="48" color="grey-lighten-1">mdi-headphones</v-icon>
          <div class="mt-2 text-grey">暂无客服链接</div>
          <v-btn class="mt-4" color="primary" variant="tonal" @click="openDialog()">
            添加客服链接
          </v-btn>
        </div>
      </template>
    </v-data-table>

    <!-- 添加/编辑对话框 -->
    <v-dialog v-model="dialogVisible" max-width="500" persistent>
      <v-card>
        <v-card-title>
          {{ editingLink ? '编辑客服链接' : '添加客服链接' }}
        </v-card-title>
        <v-divider />
        <v-card-text>
          <v-form ref="formRef" @submit.prevent="saveLink">
            <v-text-field
              v-model="form.name"
              label="名称"
              placeholder="如：客服小王"
              :rules="[v => !!v || '请输入名称']"
              required
              class="mb-3"
            />
            <v-text-field
              v-model="form.url"
              label="链接地址"
              placeholder="https://..."
              :rules="[
                v => !!v || '请输入链接地址',
                v => /^https?:\/\/.+/.test(v) || '请输入有效的 HTTP/HTTPS 链接'
              ]"
              required
              class="mb-3"
            />
            <v-switch
              v-model="form.active"
              label="启用"
              color="primary"
              hide-details
            />
          </v-form>
        </v-card-text>
        <v-divider />
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="dialogVisible = false">取消</v-btn>
          <v-btn color="primary" :loading="saving" @click="saveLink">
            保存
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 删除确认对话框 -->
    <v-dialog v-model="deleteDialogVisible" max-width="400">
      <v-card>
        <v-card-title>确认删除</v-card-title>
        <v-card-text>
          确定要删除客服链接「{{ deletingLink?.name }}」吗？此操作不可恢复。
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="deleteDialogVisible = false">取消</v-btn>
          <v-btn color="error" :loading="deleting" @click="deleteLink">
            删除
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { customerServiceApi, type CustomerServiceLink } from '@/api/customerService'

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '客服配置', disabled: true },
]

const loading = ref(false)
const saving = ref(false)
const deleting = ref(false)
const links = ref<CustomerServiceLink[]>([])

const headers = [
  { title: '名称', key: 'name', width: '150px' },
  { title: '链接', key: 'url' },
  { title: '状态', key: 'status', width: '100px' },
  { title: '创建时间', key: 'created_at', width: '180px' },
  { title: '操作', key: 'actions', width: '120px', sortable: false },
]

// 表单
const dialogVisible = ref(false)
const formRef = ref()
const editingLink = ref<CustomerServiceLink | null>(null)
const form = reactive({
  name: '',
  url: '',
  active: true,
})

// 删除
const deleteDialogVisible = ref(false)
const deletingLink = ref<CustomerServiceLink | null>(null)

// 加载列表
const loadLinks = async () => {
  loading.value = true
  try {
    const { data } = await customerServiceApi.list()
    links.value = data.data.links
  } catch {
    // handled by interceptor
  } finally {
    loading.value = false
  }
}

// 打开对话框
const openDialog = (link?: CustomerServiceLink) => {
  editingLink.value = link || null
  if (link) {
    form.name = link.name
    form.url = link.url
    form.active = link.status === 'active'
  } else {
    form.name = ''
    form.url = ''
    form.active = true
  }
  dialogVisible.value = true
}

// 保存
const saveLink = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  saving.value = true
  try {
    const params = {
      name: form.name,
      url: form.url,
      status: form.active ? 'active' as const : 'inactive' as const,
    }

    if (editingLink.value) {
      await customerServiceApi.update(editingLink.value.id, params)
    } else {
      await customerServiceApi.create(params)
    }

    dialogVisible.value = false
    loadLinks()
  } catch {
    // handled by interceptor
  } finally {
    saving.value = false
  }
}

// 确认删除
const confirmDelete = (link: CustomerServiceLink) => {
  deletingLink.value = link
  deleteDialogVisible.value = true
}

// 删除
const deleteLink = async () => {
  if (!deletingLink.value) return

  deleting.value = true
  try {
    await customerServiceApi.delete(deletingLink.value.id)
    deleteDialogVisible.value = false
    loadLinks()
  } catch {
    // handled by interceptor
  } finally {
    deleting.value = false
  }
}

// 格式化日期
const formatDate = (dateStr: string) => {
  return new Date(dateStr).toLocaleString('zh-CN', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
  })
}

onMounted(() => {
  loadLinks()
})
</script>

<style scoped>
.url-cell {
  display: flex;
  align-items: center;
  gap: 4px;
  max-width: 300px;
}

.url-cell span {
  flex: 1;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
</style>
