<template>
  <v-dialog v-model="dialogVisible" max-width="500">
    <v-card>
      <v-card-title>发货</v-card-title>
      <v-card-text>
        <v-alert v-if="error" type="error" class="mb-4" closable @click:close="error = ''">
          {{ error }}
        </v-alert>
        <v-select
          v-model="form.shipping_type"
          :items="shippingTypeOptions"
          label="发货类型"
          class="mb-4"
        />
        <template v-if="form.shipping_type === 'physical'">
          <v-autocomplete
            v-model="form.shipping_company"
            :items="allCompanies"
            item-title="name"
            item-value="code"
            label="物流公司"
            placeholder="搜索或选择物流公司"
            :rules="[v => !!v || '请选择物流公司']"
            no-data-text="无匹配结果"
            clearable
            class="mb-4"
          >
            <template #selection="{ item }">
              {{ item.raw.name }}
            </template>
          </v-autocomplete>
          <v-text-field
            v-model="form.shipping_no"
            label="物流单号"
            placeholder="请输入物流单号"
            :rules="[v => !!v || '请填写物流单号']"
            :loading="detectingCompany"
            @update:model-value="handleTrackingNoChange"
          />
          <div v-if="detectedCompanies.length > 0" class="mt-2 mb-2">
            <div class="text-caption text-grey mb-1">识别结果，点击选择：</div>
            <div class="d-flex flex-wrap ga-2">
              <v-chip
                v-for="company in detectedCompanies"
                :key="company.code"
                :color="form.shipping_company === company.code ? 'primary' : 'default'"
                :variant="form.shipping_company === company.code ? 'elevated' : 'tonal'"
                size="small"
                style="cursor: pointer"
                @click="form.shipping_company = company.code"
              >
                {{ company.name }}
              </v-chip>
            </div>
          </div>
          <div v-else-if="detectHint" class="text-caption text-grey mt-1">{{ detectHint }}</div>
          <v-textarea
            v-model="form.remark"
            label="备注"
            placeholder="包裹备注（可选）"
            rows="2"
            class="mt-4"
          />
        </template>
      </v-card-text>
      <v-card-actions>
        <v-spacer />
        <v-btn variant="text" @click="close">取消</v-btn>
        <v-btn color="primary" :loading="loading" :disabled="!canSubmit" @click="handleSubmit">
          确认发货
        </v-btn>
      </v-card-actions>
    </v-card>
  </v-dialog>
</template>

<script setup lang="ts">
import { ref, reactive, computed, watch } from 'vue'
import { debounce } from 'lodash-es'
import ordersApi, { type Order } from '@/api/orders'
import expressCompaniesApi, { type ExpressCompany } from '@/api/expressCompanies'
import { extractErrorMessage } from '@/api'
import { useToastStore } from '@/stores/toast'
import { useEnumsStore } from '@/stores/enums'

interface Props {
  modelValue: boolean
  order: Order | null
}

const props = defineProps<Props>()
const emit = defineEmits<{
  'update:modelValue': [value: boolean]
  'success': []
}>()

const toast = useToastStore()
const enumsStore = useEnumsStore()

const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

const loading = ref(false)
const error = ref('')
const allCompanies = ref<ExpressCompany[]>([])
const detectedCompanies = ref<ExpressCompany[]>([])
const detectingCompany = ref(false)
const detectHint = ref('')

const form = reactive({
  shipping_type: 'physical' as 'physical' | 'virtual',
  shipping_company: '',
  shipping_no: '',
  remark: ''
})

// 从 store 获取发货类型选项
const shippingTypeOptions = computed(() => enumsStore.orderShippingTypeOptions)

const canSubmit = computed(() => {
  if (form.shipping_type === 'virtual') return true
  return form.shipping_company.trim() !== '' && form.shipping_no.trim() !== ''
})

// 加载快递公司列表
const fetchCompanies = async () => {
  try {
    const { data } = await expressCompaniesApi.list({ per_page: 5000 })
    allCompanies.value = data.data.express_companies
  } catch {
    // 静默失败，用户仍可手动搜索
  }
}

// 自动识别快递公司（防抖）
const detectCompany = debounce(async (trackingNo: string) => {
  if (!trackingNo || trackingNo.trim().length < 5) {
    detectedCompanies.value = []
    detectHint.value = ''
    return
  }
  detectingCompany.value = true
  try {
    const { data } = await expressCompaniesApi.detect(trackingNo.trim())
    detectedCompanies.value = data.data.companies || []
    if (detectedCompanies.value.length === 0) {
      detectHint.value = '未识别到快递公司，请手动选择'
    } else if (detectedCompanies.value.length === 1 && !form.shipping_company) {
      form.shipping_company = detectedCompanies.value[0].code
      detectHint.value = ''
    } else {
      detectHint.value = ''
    }
  } catch {
    detectedCompanies.value = []
    detectHint.value = ''
  } finally {
    detectingCompany.value = false
  }
}, 500)

const handleTrackingNoChange = (value: string) => {
  detectCompany(value)
}

// 重置表单
watch(() => props.modelValue, (visible) => {
  if (visible) {
    form.shipping_type = 'physical'
    form.shipping_company = ''
    form.shipping_no = ''
    form.remark = ''
    error.value = ''
    detectedCompanies.value = []
    detectHint.value = ''
    if (allCompanies.value.length === 0) {
      fetchCompanies()
    }
  }
})

const close = () => {
  dialogVisible.value = false
}

const handleSubmit = async () => {
  if (!props.order) return
  
  error.value = ''
  loading.value = true
  
  try {
    await ordersApi.ship(props.order.order_no, {
      shipping_type: form.shipping_type,
      shipping_company: form.shipping_company,
      shipping_no: form.shipping_no,
      remark: form.remark
    })
    close()
    toast.success('发货成功')
    emit('success')
  } catch (e) {
    error.value = extractErrorMessage(e, '发货失败，请重试')
  } finally {
    loading.value = false
  }
}
</script>
