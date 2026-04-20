<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>扩展信息</h1>
          <p>定义商品的额外属性字段</p>
        </div>
        <v-btn color="primary" prepend-icon="mdi-plus" @click="addField">
          添加字段
        </v-btn>
      </div>
    </div>

    <v-card v-if="loading" class="pa-6">
      <div class="text-center">
        <v-progress-circular indeterminate color="primary" />
        <div class="mt-2 text-body-2 text-grey">加载中...</div>
      </div>
    </v-card>

    <template v-else>
      <!-- 字段列表 -->
      <v-card v-if="fields.length > 0">
        <v-list lines="two">
          <v-list-item
            v-for="(field, index) in fields"
            :key="index"
            class="py-3"
          >
            <template #prepend>
              <v-icon color="grey">{{ getFieldIcon(field.type) }}</v-icon>
            </template>

            <v-list-item-title class="font-weight-medium">
              {{ field.name }}
              <v-chip v-if="field.required" size="x-small" color="error" class="ml-2">
                必填
              </v-chip>
            </v-list-item-title>
            <v-list-item-subtitle>
              {{ getFieldTypeLabel(field.type) }}
              <template v-if="field.type === 'select' && field.options.length > 0">
                - 选项: {{ field.options.join(', ') }}
              </template>
            </v-list-item-subtitle>

            <template #append>
              <v-btn icon variant="text" size="small" @click="editField(index)">
                <v-icon>mdi-pencil</v-icon>
              </v-btn>
              <v-btn icon variant="text" size="small" color="error" @click="removeField(index)">
                <v-icon>mdi-delete</v-icon>
              </v-btn>
            </template>
          </v-list-item>
        </v-list>
      </v-card>

      <!-- 空状态 -->
      <v-card v-else class="pa-8 text-center">
        <v-icon size="64" color="grey-lighten-1">mdi-form-textbox</v-icon>
        <div class="text-h6 text-grey mt-4">暂无扩展信息</div>
        <div class="text-body-2 text-grey mt-1">
          点击"添加字段"来创建商品的额外属性
        </div>
        <v-btn class="mt-4" color="primary" variant="outlined" @click="addField">
          添加第一个字段
        </v-btn>
      </v-card>

      <!-- 保存按钮 -->
      <div v-if="hasChanges" class="mt-4 d-flex justify-end">
        <v-btn variant="outlined" class="mr-2" @click="resetChanges">
          取消
        </v-btn>
        <v-btn color="primary" :loading="saving" @click="saveFields">
          保存更改
        </v-btn>
      </div>
    </template>

    <!-- 编辑对话框 -->
    <v-dialog v-model="dialog" max-width="500" persistent>
      <v-card>
        <v-card-title class="text-h6">
          {{ editingIndex === -1 ? '添加字段' : '编辑字段' }}
        </v-card-title>
        <v-card-text class="pt-4">
          <v-form ref="formRef" @submit.prevent="saveField">
            <v-text-field
              v-model="editingField.name"
              label="字段名称"
              :rules="[v => !!v || '请输入字段名称', v => !isDuplicateName(v) || '字段名称已存在']"
              variant="outlined"
              class="mb-3"
              required
            />

            <v-select
              v-model="editingField.type"
              label="字段类型"
              :items="fieldTypes"
              item-title="label"
              item-value="value"
              variant="outlined"
              class="mb-3"
            />

            <v-switch
              v-model="editingField.required"
              label="必填字段"
              color="primary"
              hide-details
              class="mb-3"
            />

            <!-- 选择类型时显示选项配置 -->
            <template v-if="editingField.type === 'select'">
              <v-divider class="my-3" />
              <div class="text-subtitle-2 mb-2">选项配置</div>
              <div
                v-for="(option, optIndex) in editingField.options"
                :key="optIndex"
                class="d-flex align-center mb-2"
              >
                <v-text-field
                  v-model="editingField.options[optIndex]"
                  :label="`选项 ${optIndex + 1}`"
                  variant="outlined"
                  density="compact"
                  hide-details
                />
                <v-btn
                  icon
                  variant="text"
                  size="small"
                  color="error"
                  class="ml-2"
                  @click="removeOption(optIndex)"
                >
                  <v-icon>mdi-minus-circle</v-icon>
                </v-btn>
              </div>
              <v-btn variant="text" size="small" color="primary" @click="addOption">
                <v-icon start>mdi-plus</v-icon>
                添加选项
              </v-btn>
            </template>
          </v-form>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="closeDialog">取消</v-btn>
          <v-btn color="primary" variant="flat" @click="saveField">确定</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { getCustomFields, updateCustomFields, type CustomField } from '@/api/customFields'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'

const toast = useToastStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商品管理', to: { name: 'products' } },
  { title: '扩展信息', disabled: true }
]

const loading = ref(true)
const saving = ref(false)
const fields = ref<CustomField[]>([])
const originalFields = ref<CustomField[]>([])
const dialog = ref(false)
const editingIndex = ref(-1)
const editingField = ref<CustomField>({
  name: '',
  type: 'text',
  required: false,
  options: []
})
const formRef = ref()

const fieldTypes = [
  { label: '文本', value: 'text' },
  { label: '数字', value: 'number' },
  { label: '下拉选择', value: 'select' }
]

const hasChanges = computed(() => {
  return JSON.stringify(fields.value) !== JSON.stringify(originalFields.value)
})

const getFieldIcon = (type: string) => {
  const icons: Record<string, string> = {
    text: 'mdi-format-text',
    number: 'mdi-numeric',
    select: 'mdi-form-dropdown'
  }
  return icons[type] || 'mdi-form-textbox'
}

const getFieldTypeLabel = (type: string) => {
  const labels: Record<string, string> = {
    text: '文本输入',
    number: '数字输入',
    select: '下拉选择'
  }
  return labels[type] || type
}

const isDuplicateName = (name: string) => {
  return fields.value.some((f, i) => i !== editingIndex.value && f.name === name)
}

const addField = () => {
  editingIndex.value = -1
  editingField.value = {
    name: '',
    type: 'text',
    required: false,
    options: []
  }
  dialog.value = true
}

const editField = (index: number) => {
  editingIndex.value = index
  editingField.value = { ...fields.value[index], options: [...fields.value[index].options] }
  dialog.value = true
}

const removeField = (index: number) => {
  fields.value.splice(index, 1)
}

const addOption = () => {
  editingField.value.options.push('')
}

const removeOption = (index: number) => {
  editingField.value.options.splice(index, 1)
}

const saveField = async () => {
  const valid = await formRef.value?.validate()
  if (!valid?.valid) return

  // 过滤空选项
  let options: string[] = []
  if (editingField.value.type === 'select') {
    options = editingField.value.options.filter(o => o.trim())
  }

  // 创建新对象（深拷贝 options）
  const fieldToSave = {
    name: editingField.value.name,
    type: editingField.value.type,
    required: editingField.value.required,
    options: [...options]
  }

  if (editingIndex.value === -1) {
    fields.value.push(fieldToSave)
  } else {
    fields.value[editingIndex.value] = fieldToSave
  }

  closeDialog()
}

const closeDialog = () => {
  dialog.value = false
  formRef.value?.reset()
}

const resetChanges = () => {
  fields.value = JSON.parse(JSON.stringify(originalFields.value))
}

const saveFields = async () => {
  saving.value = true
  try {
    const response = await updateCustomFields(fields.value)
    fields.value = response.data.data.custom_fields
    originalFields.value = JSON.parse(JSON.stringify(fields.value))
    toast.success('扩展信息保存成功')
  } catch {
    // error handled by interceptor
  } finally {
    saving.value = false
  }
}

const fetchFields = async () => {
  loading.value = true
  try {
    const response = await getCustomFields()
    fields.value = response.data.data.custom_fields || []
    originalFields.value = JSON.parse(JSON.stringify(fields.value))
  } catch {
    // error handled by interceptor
  } finally {
    loading.value = false
  }
}

onMounted(fetchFields)
</script>
