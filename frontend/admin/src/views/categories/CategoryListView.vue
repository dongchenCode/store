<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>分类管理</h1>
          <p>管理商品分类</p>
        </div>
        <div class="d-flex align-center">
          <v-btn variant="tonal" prepend-icon="mdi-refresh" class="mr-4" @click="fetchCategories">
            刷新
          </v-btn>
          <v-btn color="primary" prepend-icon="mdi-plus" @click="openCreateDialog">
            新建分类
          </v-btn>
        </div>
      </div>
    </div>

    <v-card>
      <v-card-text>
        <div v-if="loading" class="text-center py-4">
          <v-progress-circular indeterminate color="primary" />
        </div>
        <div v-else-if="treeData.length === 0" class="text-center text-grey py-4">
          暂无分类
        </div>
        <div v-else class="category-tree">
          <CategoryTreeNode
            v-for="node in treeData"
            :key="node.id"
            :node="node"
            @edit="openEditDialog"
            @delete="confirmDelete"
            @update-sort="handleUpdateSort"
          />
        </div>
      </v-card-text>
    </v-card>

    <!-- 新建/编辑对话框 -->
    <v-dialog v-model="dialog" max-width="500">
      <v-card>
        <v-card-title>
          {{ editingCategory ? '编辑分类' : '新建分类' }}
        </v-card-title>
        <v-card-text>
          <v-form ref="formRef" autocomplete="off">
            <v-text-field
              v-model="form.path"
              label="分类路径"
              placeholder="例如：数码/手机配件/保护壳"
              :rules="[v => !!v || '分类路径必填']"
              :disabled="!!editingCategory"
              hint="使用 / 分隔多级分类，父分类不存在时会自动创建"
              persistent-hint
              autocomplete="off"
              class="mb-2"
            />
            <v-text-field
              v-model="form.name"
              label="分类名称"
              hint="留空则自动使用路径最后一级"
              autocomplete="off"
              class="mb-2"
            />
            <v-textarea
              v-model="form.description"
              label="描述"
              rows="2"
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
          确定要删除分类「{{ deletingCategory?.path }}」吗？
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
  </div>
</template>

<style scoped>
.category-tree {
  padding: 8px 0;
}
</style>

<script setup lang="ts">
import { ref, reactive, onMounted, computed } from 'vue'
import { useRouter } from 'vue-router'
import { categoryApi, type Category } from '@/api/categories'
import Breadcrumb from '@/components/Breadcrumb.vue'
import CategoryTreeNode from '@/components/CategoryTreeNode.vue'
import { useToastStore } from '@/stores/toast'

const router = useRouter()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '分类管理', disabled: true },
]

interface TreeNode extends Category {
  children?: TreeNode[]
}

const categories = ref<Category[]>([])
const loading = ref(false)

const toast = useToastStore()

// 构建树形数据
const treeData = computed(() => {
  const buildTree = (parentPath: string | null, level: number): TreeNode[] => {
    const nodes = categories.value
      .filter(c => {
        if (level === 1) {
          return c.level === 1
        }
        const cParentPath = c.path.split('/').slice(0, -1).join('/')
        return cParentPath === parentPath
      })
      .sort((a, b) => a.sort_order - b.sort_order)
      .map(c => ({
        ...c,
        children: buildTree(c.path, level + 1)
      }))
    
    return nodes
  }

  return buildTree(null, 1)
})

const dialog = ref(false)
const formRef = ref()
const saving = ref(false)
const editingCategory = ref<Category | null>(null)
const form = reactive({
  path: '',
  name: '',
  description: '',
})

const deleteDialog = ref(false)
const deleting = ref(false)
const deletingCategory = ref<Category | null>(null)

const fetchCategories = async () => {
  loading.value = true
  try {
    const response = await categoryApi.list({})
    categories.value = response.data.data.categories
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loading.value = false
  }
}

const goToProducts = (path: string) => {
  router.push({ name: 'products', query: { category_path: path } })
}

const openCreateDialog = () => {
  editingCategory.value = null
  Object.assign(form, {
    path: '',
    name: '',
    description: '',
  })
  dialog.value = true
}

const openEditDialog = (category: Category) => {
  editingCategory.value = category
  Object.assign(form, {
    path: category.path,
    name: category.name,
    description: category.description || '',
  })
  dialog.value = true
}

const handleSave = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  saving.value = true
  try {
    const data = {
      path: form.path,
      name: form.name || undefined,
      description: form.description || undefined,
    }

    if (editingCategory.value) {
      await categoryApi.update(editingCategory.value.id, data)
      toast.success('分类更新成功')
    } else {
      await categoryApi.create(data)
      toast.success('分类创建成功')
    }
    dialog.value = false
    fetchCategories()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    saving.value = false
  }
}

const confirmDelete = (category: Category) => {
  deletingCategory.value = category
  deleteDialog.value = true
}

const handleDelete = async () => {
  if (!deletingCategory.value) return

  deleting.value = true
  try {
    await categoryApi.delete(deletingCategory.value.id)
    toast.success('分类删除成功')
    deleteDialog.value = false
    fetchCategories()
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    deleting.value = false
  }
}

const handleUpdateSort = async (payload: { node: Category; sortOrder: number }) => {
  const { node, sortOrder } = payload
  try {
    await categoryApi.update(node.id, { sort_order: sortOrder })
    toast.success('排序已更新')
    await fetchCategories()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

onMounted(() => {
  fetchCategories()
})
</script>
