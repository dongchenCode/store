<template>
  <v-dialog v-model="dialogVisible" max-width="700" persistent>
    <v-card>
      <v-card-title class="d-flex justify-space-between align-center">
        <span>导出订单</span>
        <v-btn icon variant="text" size="small" @click="close">
          <v-icon>mdi-close</v-icon>
        </v-btn>
      </v-card-title>
      <v-divider />
      <v-card-text class="pt-4">
        <!-- 筛选条件 -->
        <div class="text-subtitle-2 mb-2">筛选条件</div>
        <v-row dense>
          <v-col cols="6">
            <v-select
              v-model="form.status"
              :items="[{ title: '全部状态', value: '' }, ...statusOptions]"
              label="订单状态"
              density="compact"
              hide-details
            />
          </v-col>
          <v-col cols="6">
            <v-text-field
              v-model="form.order_no"
              label="订单号"
              density="compact"
              hide-details
              clearable
            />
          </v-col>
          <v-col cols="6">
            <v-text-field
              v-model="form.start_date"
              label="开始日期"
              type="date"
              density="compact"
              hide-details
            />
          </v-col>
          <v-col cols="6">
            <v-text-field
              v-model="form.end_date"
              label="结束日期"
              type="date"
              density="compact"
              hide-details
            />
          </v-col>
        </v-row>

        <v-divider class="my-4" />

        <!-- 选择导出字段 -->
        <div class="text-subtitle-2 mb-2 d-flex align-center">
          选择导出字段
          <span class="text-caption text-grey ml-2">（按选择顺序导出）</span>
          <v-btn
            variant="text"
            size="x-small"
            :color="allFieldsSelected ? 'error' : 'primary'"
            class="ml-2"
            @click="toggleAllFields"
          >
            {{ allFieldsSelected ? '取消全选' : '全选' }}
          </v-btn>
        </div>
        <div v-if="loadingFields" class="text-center py-4">
          <v-progress-circular indeterminate size="24" />
        </div>
        <div v-else>
          <div v-for="group in groupedFields" :key="group.name" class="mb-3">
            <div class="text-caption text-grey mb-1">{{ group.name }}</div>
            <div class="d-flex flex-wrap ga-2">
              <v-chip
                v-for="field in group.fields"
                :key="field.key"
                :color="isFieldSelected(field.key) ? 'primary' : 'default'"
                :variant="isFieldSelected(field.key) ? 'flat' : 'outlined'"
                size="small"
                class="cursor-pointer"
                @click="toggleField(field.key)"
              >
                {{ field.label }}
                <template v-if="isFieldSelected(field.key)" #append>
                  <span class="ml-1 text-caption">({{ getFieldOrder(field.key) }})</span>
                </template>
              </v-chip>
            </div>
          </div>
        </div>

        <v-divider class="my-4" />

        <!-- 归类排序 -->
        <div class="text-subtitle-2 mb-2">
          归类排序
          <span class="text-caption text-grey ml-2">（可选，相同值的记录会相邻）</span>
        </div>
        <v-select
          v-model="form.group_by"
          :items="groupByOptions"
          item-title="title"
          item-value="value"
          label="选择归类字段"
          multiple
          chips
          closable-chips
          density="compact"
          hide-details
        />
      </v-card-text>
      <v-divider />
      <v-card-actions>
        <div class="text-caption text-grey">
          已选 {{ form.fields.length }} 个字段
        </div>
        <v-btn 
          v-if="form.fields.length > 0" 
          variant="text" 
          size="small" 
          color="error"
          @click="clearFields"
        >
          清空选择
        </v-btn>
        <v-spacer />
        <v-btn variant="text" @click="close">取消</v-btn>
        <v-btn 
          color="primary" 
          :loading="exporting" 
          :disabled="form.fields.length === 0"
          @click="handleExport"
        >
          导出 Excel
        </v-btn>
      </v-card-actions>
    </v-card>
  </v-dialog>
</template>

<script setup lang="ts">
import { ref, reactive, computed, watch } from 'vue'
import ordersApi, { type ExportField } from '@/api/orders'
import { useToastStore } from '@/stores/toast'
import { useEnumsStore } from '@/stores/enums'

interface Props {
  modelValue: boolean
  initialStatus?: string
  initialOrderNo?: string
}

const props = withDefaults(defineProps<Props>(), {
  initialStatus: '',
  initialOrderNo: ''
})

const emit = defineEmits<{
  'update:modelValue': [value: boolean]
}>()

const toast = useToastStore()
const enumsStore = useEnumsStore()

const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

const loadingFields = ref(false)
const exporting = ref(false)
const exportFields = ref<ExportField[]>([])
const groupableFields = ref<ExportField[]>([])

const form = reactive({
  status: '',
  order_no: '',
  start_date: '',
  end_date: '',
  fields: [] as string[],
  group_by: [] as string[]
})

// 从 store 获取状态选项
const statusOptions = computed(() => enumsStore.orderStatusOptions)

// 按分组整理字段
const groupedFields = computed(() => {
  const groups: Record<string, { name: string; fields: ExportField[] }> = {}
  for (const field of exportFields.value) {
    if (!groups[field.group]) {
      groups[field.group] = { name: field.group, fields: [] }
    }
    groups[field.group].fields.push(field)
  }
  return Object.values(groups)
})

const groupByOptions = computed(() => {
  return groupableFields.value.map(field => ({
    title: field.label,
    value: field.key
  }))
})

const allFieldKeys = computed(() => exportFields.value.map(f => f.key))
const allFieldsSelected = computed(() => allFieldKeys.value.length > 0 && allFieldKeys.value.every(k => form.fields.includes(k)))

const toggleAllFields = () => {
  if (allFieldsSelected.value) {
    form.fields = []
  } else {
    const selected = new Set(form.fields)
    for (const key of allFieldKeys.value) {
      if (!selected.has(key)) {
        form.fields.push(key)
      }
    }
  }
}

const isFieldSelected = (key: string) => form.fields.includes(key)
const getFieldOrder = (key: string) => form.fields.indexOf(key) + 1

const toggleField = (key: string) => {
  const index = form.fields.indexOf(key)
  if (index === -1) {
    form.fields.push(key)
  } else {
    form.fields.splice(index, 1)
  }
}

const clearFields = () => {
  form.fields = []
  form.group_by = []
}

// 常用字段，打开弹窗时默认选中
const DEFAULT_FIELDS = [
  'order_no', 'status', 'created_at',
  'total_amount', 'shipping_fee',
  'shipping_receiver', 'shipping_phone', 'shipping_full_address',
  'product_name', 'product_specs', 'product_quantity', 'product_unit_price', 'product_total_price'
]

// 打开时加载字段并初始化表单
watch(() => props.modelValue, async (visible) => {
  if (visible) {
    form.status = props.initialStatus
    form.order_no = props.initialOrderNo
    form.start_date = ''
    form.end_date = ''
    form.group_by = []
    
    if (exportFields.value.length === 0) {
      loadingFields.value = true
      try {
        const response = await ordersApi.getExportFields()
        exportFields.value = response.data.data.fields
        groupableFields.value = response.data.data.groupable_fields || []
      } finally {
        loadingFields.value = false
      }
    }

    // 默认选中常用字段（仅保留实际存在的字段）
    const available = new Set(exportFields.value.map(f => f.key))
    form.fields = DEFAULT_FIELDS.filter(k => available.has(k))
  }
})

const close = () => {
  dialogVisible.value = false
}

const handleExport = async () => {
  if (form.fields.length === 0) {
    toast.error('请选择导出字段')
    return
  }

  exporting.value = true
  try {
    const response = await ordersApi.export({
      fields: form.fields,
      group_by: form.group_by.length > 0 ? form.group_by : undefined,
      status: form.status || undefined,
      order_no: form.order_no || undefined,
      start_date: form.start_date || undefined,
      end_date: form.end_date || undefined
    })

    // 下载文件
    const blob = new Blob([response.data], { 
      type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' 
    })
    const url = window.URL.createObjectURL(blob)
    const link = document.createElement('a')
    link.href = url
    link.download = `orders_${new Date().toISOString().slice(0, 10)}.xlsx`
    document.body.appendChild(link)
    link.click()
    document.body.removeChild(link)
    window.URL.revokeObjectURL(url)

    close()
    toast.success('导出成功')
  } finally {
    exporting.value = false
  }
}
</script>

<style scoped>
.cursor-pointer {
  cursor: pointer;
}
</style>
