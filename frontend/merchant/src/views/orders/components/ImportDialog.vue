<template>
  <v-dialog v-model="dialogVisible" max-width="550" persistent>
    <v-card>
      <v-card-title class="d-flex justify-space-between align-center">
        <span>导入发货</span>
        <v-btn icon variant="text" size="small" @click="close">
          <v-icon>mdi-close</v-icon>
        </v-btn>
      </v-card-title>
      <v-divider />
      <v-card-text class="pt-4">
        <!-- 步骤1：下载模板 -->
        <div v-if="!result" class="mb-4">
          <div class="text-subtitle-2 mb-2">步骤 1：下载模板</div>
          <v-btn variant="outlined" size="small" :loading="downloadingTemplate" @click="downloadTemplate">
            <v-icon start>mdi-download</v-icon>
            下载导入模板
          </v-btn>
          <div class="text-caption text-grey mt-2">
            模板包含：订单号、发货类型、物流公司、物流单号、备注
          </div>
        </div>

        <!-- 步骤2：上传文件 -->
        <div v-if="!result">
          <div class="text-subtitle-2 mb-2">步骤 2：上传文件</div>
          <v-file-input
            v-model="file"
            label="选择 Excel 文件"
            accept=".xlsx,.xls,.csv"
            prepend-icon="mdi-file-excel"
            variant="outlined"
            density="compact"
            :disabled="importing"
            show-size
          />
          <v-alert type="info" variant="tonal" density="compact" class="mt-2">
            <ul class="pl-4 mb-0">
              <li>发货类型：填写"实物发货"或"虚拟发货"</li>
              <li>实物发货必须填写物流公司和物流单号</li>
              <li>虚拟发货可不填物流信息</li>
              <li>备注为可选字段</li>
            </ul>
          </v-alert>
        </div>

        <!-- 导入结果 -->
        <div v-if="result">
          <v-alert 
            :type="result.failed === 0 ? 'success' : (result.success > 0 ? 'warning' : 'error')" 
            variant="tonal"
            class="mb-4"
          >
            <div class="font-weight-medium">导入完成</div>
            <div>共 {{ result.total }} 条，成功 {{ result.success }} 条，失败 {{ result.failed }} 条</div>
          </v-alert>

          <div v-if="result.errors.length > 0">
            <div class="text-subtitle-2 mb-2">错误详情</div>
            <v-table density="compact" class="border rounded">
              <thead>
                <tr>
                  <th style="width: 80px">行号</th>
                  <th>错误信息</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="error in result.errors" :key="error.row">
                  <td>{{ error.row }}</td>
                  <td class="text-error">{{ error.message }}</td>
                </tr>
              </tbody>
            </v-table>
          </div>
        </div>
      </v-card-text>
      <v-divider />
      <v-card-actions>
        <v-spacer />
        <template v-if="!result">
          <v-btn variant="text" @click="close">取消</v-btn>
          <v-btn 
            color="primary" 
            :loading="importing" 
            :disabled="!file"
            @click="handleImport"
          >
            开始导入
          </v-btn>
        </template>
        <template v-else>
          <v-btn variant="text" @click="reset">继续导入</v-btn>
          <v-btn color="primary" @click="close">完成</v-btn>
        </template>
      </v-card-actions>
    </v-card>
  </v-dialog>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import ordersApi, { type ImportResult } from '@/api/orders'
import { useToastStore } from '@/stores/toast'

interface Props {
  modelValue: boolean
}

const props = defineProps<Props>()
const emit = defineEmits<{
  'update:modelValue': [value: boolean]
  'success': []
}>()

const toast = useToastStore()

const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

const file = ref<File | null>(null)
const importing = ref(false)
const downloadingTemplate = ref(false)
const result = ref<ImportResult | null>(null)

// 重置状态
watch(() => props.modelValue, (visible) => {
  if (visible) {
    file.value = null
    result.value = null
  }
})

const reset = () => {
  file.value = null
  result.value = null
}

const close = () => {
  // 如果有成功导入的订单，触发刷新
  if (result.value && result.value.success > 0) {
    emit('success')
  }
  dialogVisible.value = false
}

const downloadTemplate = async () => {
  downloadingTemplate.value = true
  try {
    const response = await ordersApi.getImportTemplate()
    const blob = new Blob([response.data], {
      type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    })
    const url = window.URL.createObjectURL(blob)
    const link = document.createElement('a')
    link.href = url
    link.download = 'shipping_import_template.xlsx'
    document.body.appendChild(link)
    link.click()
    document.body.removeChild(link)
    window.URL.revokeObjectURL(url)
  } finally {
    downloadingTemplate.value = false
  }
}

const handleImport = async () => {
  if (!file.value) {
    toast.error('请选择文件')
    return
  }

  importing.value = true
  try {
    const response = await ordersApi.importShipping(file.value)
    result.value = response.data.data
    
    if (result.value.success > 0) {
      emit('success')
    }
  } finally {
    importing.value = false
  }
}
</script>
