<template>
  <div class="spec-editor">
    <!-- 规格选项定义 -->
    <v-card variant="outlined" class="mb-4">
      <v-card-title class="text-subtitle-1 d-flex justify-space-between align-center">
        <span>规格选项</span>
        <v-btn
          size="small"
          variant="text"
          color="primary"
          :disabled="specOptions.length >= 3"
          @click="addSpecOption"
        >
          <v-icon start size="small">mdi-plus</v-icon>
          添加规格
        </v-btn>
      </v-card-title>
      <v-divider />
      <v-card-text>
        <div v-if="specOptions.length === 0" class="text-center text-grey py-4">
          <v-icon size="32" class="mb-2">mdi-tag-multiple-outline</v-icon>
          <div>请添加规格选项（如：颜色、尺码）</div>
          <div class="text-caption mt-1">每个商品至少需要一个规格</div>
        </div>
        <div v-for="(spec, index) in specOptions" :key="index" class="spec-option-item mb-4">
          <div class="d-flex align-center ga-2 mb-2">
            <v-text-field
              v-model="spec.name"
              label="规格名称"
              placeholder="如：颜色、尺码"
              variant="outlined"
              density="compact"
              hide-details
              style="max-width: 150px"
              @update:model-value="generateSkus"
            />
            <v-btn
              icon="mdi-delete"
              size="small"
              variant="text"
              color="error"
              @click="removeSpecOption(index)"
            />
          </div>
          <v-combobox
            v-model="spec.values"
            label="规格值"
            placeholder="输入后按回车添加，如：红色、蓝色"
            variant="outlined"
            density="compact"
            multiple
            chips
            closable-chips
            hide-details
            @update:model-value="generateSkus"
          />
        </div>
      </v-card-text>
    </v-card>

    <!-- SKU 列表 -->
    <v-card v-if="skus.length > 0" variant="outlined">
      <v-card-title class="text-subtitle-1 d-flex justify-space-between align-center">
        <span>SKU 列表 ({{ skus.length }} 个)</span>
          <v-btn
            size="small"
            variant="text"
            color="primary"
            @click="batchEditDialog = true"
          >
            <v-icon start size="small">mdi-pencil</v-icon>
            批量设置
          </v-btn>
        </v-card-title>
        <v-divider />
        <v-table density="compact">
          <thead>
            <tr>
              <th style="min-width: 60px">默认</th>
              <th v-for="spec in specOptions" :key="spec.name" style="min-width: 80px">
                {{ spec.name }}
              </th>
              <th style="min-width: 120px">价格 (¥)</th>
              <th style="min-width: 120px">原价 (¥)</th>
              <th style="min-width: 80px">促销价</th>
              <th style="min-width: 100px">库存</th>
              <th style="min-width: 100px">规格图</th>
              <th style="min-width: 200px">促销设置</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="sku in skus" :key="JSON.stringify(sku.specs)">
              <td class="text-center">
                <v-btn
                  :icon="sku.is_default ? 'mdi-star' : 'mdi-star-outline'"
                  :color="sku.is_default ? 'warning' : 'grey'"
                  variant="text"
                  size="small"
                  @click="setDefaultSku(sku)"
                />
              </td>
              <td v-for="spec in specOptions" :key="spec.name" class="text-body-2">
                {{ sku.specs[spec.name] }}
              </td>
              <td>
                <v-text-field
                  v-model.number="sku.price"
                  type="number"
                  variant="outlined"
                  density="compact"
                  hide-details
                  min="0"
                  step="0.01"
                  style="min-width: 100px"
                />
              </td>
              <td>
                <v-text-field
                  v-model.number="sku.original_price"
                  type="number"
                  variant="outlined"
                  density="compact"
                  hide-details
                  min="0"
                  step="0.01"
                  style="min-width: 100px"
                />
              </td>
              <td class="text-body-2">
                <template v-if="sku.promotion_price">
                  <div class="text-error font-weight-medium">¥{{ Number(sku.promotion_price).toFixed(2) }}</div>
                  <div v-if="getDiscountRate(sku)" class="text-caption text-grey">{{ getDiscountRate(sku) }}折</div>
                </template>
                <span v-else class="text-grey">—</span>
              </td>
              <td>
                <v-text-field
                  v-model.number="sku.stock"
                  type="number"
                  variant="outlined"
                  density="compact"
                  hide-details
                  min="0"
                  style="min-width: 80px"
                />
              </td>
              <td>
                <v-btn
                  v-if="!sku.image"
                  size="small"
                  variant="text"
                  @click="selectSkuImage(sku)"
                >
                  选择
                </v-btn>
                <div v-else class="d-flex align-center ga-1">
                  <v-avatar size="32" rounded>
                    <v-img :src="sku.image" />
                  </v-avatar>
                  <v-btn
                    icon="mdi-close"
                    size="x-small"
                    variant="text"
                    @click="sku.image = null"
                  />
                </div>
              </td>
              <td>
                <!-- 促销设置 -->
                <div class="promotion-cell" @click="openPromotionDialog(sku)">
                  <template v-if="sku.promotion_price">
                    <div class="promotion-info">
                      <v-chip 
                        :color="isPromotionActive(sku) ? 'error' : 'grey'" 
                        size="x-small"
                        :variant="isPromotionActive(sku) ? 'flat' : 'outlined'"
                        class="mr-2"
                      >
                        {{ isPromotionActive(sku) ? (sku.promotion_tag || '促销中') : '未生效' }}
                      </v-chip>
                      <span v-if="sku.promotion_start || sku.promotion_end" class="promotion-time">
                        {{ formatPromotionTimeShort(sku.promotion_start, sku.promotion_end) }}
                      </span>
                      <span v-else class="text-grey text-caption">长期有效</span>
                    </div>
                  </template>
                  <template v-else>
                    <div class="promotion-empty">
                      <v-icon size="small" color="grey">mdi-sale</v-icon>
                      <span class="text-grey text-caption">点击设置</span>
                    </div>
                  </template>
                </div>
              </td>
            </tr>
          </tbody>
        </v-table>
      </v-card>

      <!-- 批量设置对话框 -->
      <v-dialog v-model="batchEditDialog" max-width="400">
        <v-card>
          <v-card-title>批量设置</v-card-title>
          <v-divider />
          <v-card-text>
            <v-text-field
              v-model.number="batchPrice"
              label="统一价格"
              type="number"
              variant="outlined"
              prefix="¥"
              min="0"
              step="0.01"
              class="mb-4"
            />
            <v-text-field
              v-model.number="batchOriginalPrice"
              label="统一原价"
              type="number"
              variant="outlined"
              prefix="¥"
              min="0"
              step="0.01"
              class="mb-4"
            />
            <v-text-field
              v-model.number="batchPromotionPrice"
              label="统一促销价"
              type="number"
              variant="outlined"
              prefix="¥"
              min="0"
              step="0.01"
              class="mb-4"
              hint="留空不修改促销价"
              persistent-hint
            />
            <v-text-field
              v-model.number="batchStock"
              label="统一库存"
              type="number"
              variant="outlined"
              min="0"
            />
          </v-card-text>
          <v-card-actions>
            <v-spacer />
            <v-btn variant="text" @click="batchEditDialog = false">取消</v-btn>
            <v-btn color="primary" @click="applyBatchEdit">应用</v-btn>
          </v-card-actions>
        </v-card>
      </v-dialog>

      <!-- 选择图片对话框 -->
      <v-dialog v-model="imageSelectDialog" max-width="500">
        <v-card>
          <v-card-title>选择规格图片</v-card-title>
          <v-divider />
          <v-card-text>
            <div v-if="productImages.length === 0" class="text-center text-grey py-4">
              请先上传商品图片
            </div>
            <div v-else class="d-flex flex-wrap ga-2">
              <v-card
                v-for="(img, idx) in productImages"
                :key="idx"
                variant="outlined"
                class="cursor-pointer"
                :class="{ 'border-primary': selectedImageForSku === img }"
                @click="selectImage(img)"
              >
                <v-img :src="img" width="80" height="80" cover />
              </v-card>
            </div>
          </v-card-text>
          <v-card-actions>
            <v-spacer />
            <v-btn variant="text" @click="imageSelectDialog = false">取消</v-btn>
            <v-btn color="primary" @click="confirmSelectImage">确定</v-btn>
          </v-card-actions>
        </v-card>
      </v-dialog>

      <!-- 促销时间设置对话框 -->
      <v-dialog v-model="promotionDialog" max-width="500">
        <v-card>
          <v-card-title>促销时间设置</v-card-title>
          <v-divider />
          <v-card-text>
            <div class="text-body-2 mb-4 text-grey">
              设置促销时间后，促销价将在指定时间范围内生效。留空表示不限时间。
            </div>
            <v-text-field
              v-model="promotionForm.promotion_price"
              label="促销价"
              type="number"
              variant="outlined"
              prefix="¥"
              min="0"
              step="0.01"
              class="mb-4"
              hint="留空表示取消促销"
              persistent-hint
            />
            <v-text-field
              v-model="promotionForm.promotion_start"
              label="促销开始时间"
              type="datetime-local"
              variant="outlined"
              class="mb-4"
              hint="留空表示立即生效"
              persistent-hint
            />
            <v-text-field
              v-model="promotionForm.promotion_end"
              label="促销结束时间"
              type="datetime-local"
              variant="outlined"
              class="mb-4"
              hint="留空表示不限结束时间"
              persistent-hint
            />
            <v-text-field
              v-model="promotionForm.promotion_tag"
              label="促销标签"
              variant="outlined"
              placeholder="例如：限时特惠、年终大促"
              hint="自定义促销标签，留空显示默认的【促销】"
              persistent-hint
              maxlength="10"
              counter
            />
          </v-card-text>
          <v-card-actions>
            <v-btn variant="text" color="error" @click="clearPromotion">清除促销</v-btn>
            <v-spacer />
            <v-btn variant="text" @click="promotionDialog = false">取消</v-btn>
            <v-btn color="primary" @click="applyPromotion">保存</v-btn>
          </v-card-actions>
        </v-card>
      </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue'

// 本地定义类型，避免循环导入问题
interface SpecOption {
  name: string
  values: string[]
}

interface ProductSku {
  id: string
  specs: Record<string, string>
  price: number
  original_price?: number | null
  stock: number
  image?: string | null
  promotion_price?: number | null
  promotion_start?: string | null
  promotion_end?: string | null
  promotion_tag?: string | null
  is_default?: boolean
}

const props = defineProps<{
  modelValue: {
    specOptions: SpecOption[]
    skus: ProductSku[]
  }
  productImages: string[]
}>()

const emit = defineEmits<{
  'update:modelValue': [value: { specOptions: SpecOption[]; skus: ProductSku[] }]
}>()

const specOptions = ref<SpecOption[]>(props.modelValue.specOptions || [])
const skus = ref<ProductSku[]>(props.modelValue.skus || [])

// 批量编辑
const batchEditDialog = ref(false)
const batchPrice = ref<number | undefined>()
const batchOriginalPrice = ref<number | undefined>()
const batchPromotionPrice = ref<number | undefined>()
const batchStock = ref<number | undefined>()

// 图片选择
const imageSelectDialog = ref(false)
const currentEditingSku = ref<ProductSku | null>(null)
const selectedImageForSku = ref<string | null>(null)

// 促销设置
const promotionDialog = ref(false)
const promotionForm = ref({
  promotion_price: null as number | null,
  promotion_start: '' as string,
  promotion_end: '' as string,
  promotion_tag: '' as string
})

// 监听 props 变化
watch(() => props.modelValue, (val) => {
  specOptions.value = val.specOptions || []
  skus.value = val.skus || []
}, { deep: true })

// 发送更新
const emitUpdate = () => {
  emit('update:modelValue', {
    specOptions: specOptions.value,
    skus: skus.value
  })
}

// 设置默认 SKU
const setDefaultSku = (sku: ProductSku) => {
  // 先清除所有 SKU 的默认状态
  skus.value.forEach(s => {
    s.is_default = false
  })
  // 设置选中的 SKU 为默认
  sku.is_default = true
  emitUpdate()
}

// 添加规格选项
const addSpecOption = () => {
  if (specOptions.value.length < 3) {
    specOptions.value.push({ name: '', values: [] })
    emitUpdate()
  }
}

// 删除规格选项
const removeSpecOption = (index: number) => {
  specOptions.value.splice(index, 1)
  generateSkus()
}

// 生成SKU组合
const generateSkus = () => {
  const validOptions = specOptions.value.filter((o: SpecOption) => o.name && o.values.length > 0)
  
  if (validOptions.length === 0) {
    skus.value = []
    emitUpdate()
    return
  }

  // 生成所有组合
  const combinations = cartesianProduct(validOptions.map((o: SpecOption) => o.values))
  
  // 创建新的SKU列表，保留已有的价格和库存
  const oldSkusMap = new Map<string, ProductSku>(
    skus.value.map((s: ProductSku) => [JSON.stringify(s.specs), s])
  )
  
  skus.value = combinations.map((combo, idx) => {
    const specs: Record<string, string> = {}
    validOptions.forEach((opt: SpecOption, i: number) => {
      specs[opt.name] = combo[i] || ''
    })
    
    const key = JSON.stringify(specs)
    const existing = oldSkusMap.get(key)
    
    return {
      id: existing?.id || '',  // 新 SKU 不生成 ID，由后端生成
      specs,
      price: existing?.price ?? 0,
      original_price: existing?.original_price ?? null,
      stock: existing?.stock ?? 0,
      image: existing?.image ?? null,
      promotion_price: existing?.promotion_price ?? null,
      promotion_start: existing?.promotion_start ?? null,
      promotion_end: existing?.promotion_end ?? null,
      promotion_tag: existing?.promotion_tag ?? null
    }
  })

  emitUpdate()
}

// 笛卡尔积
const cartesianProduct = (arrays: string[][]): string[][] => {
  if (arrays.length === 0) return [[]]
  return arrays.reduce<string[][]>((acc, arr) => {
    return acc.flatMap(x => arr.map(y => [...x, y]))
  }, [[]])
}

// 批量设置
const applyBatchEdit = () => {
  skus.value.forEach((sku: ProductSku) => {
    if (batchPrice.value !== undefined) sku.price = batchPrice.value
    if (batchOriginalPrice.value !== undefined) sku.original_price = batchOriginalPrice.value
    if (batchPromotionPrice.value !== undefined) sku.promotion_price = batchPromotionPrice.value
    if (batchStock.value !== undefined) sku.stock = batchStock.value
  })
  batchEditDialog.value = false
  batchPrice.value = undefined
  batchOriginalPrice.value = undefined
  batchPromotionPrice.value = undefined
  batchStock.value = undefined
  emitUpdate()
}

// 选择SKU图片
const selectSkuImage = (sku: ProductSku) => {
  currentEditingSku.value = sku
  selectedImageForSku.value = sku.image || null
  imageSelectDialog.value = true
}

const selectImage = (img: string) => {
  selectedImageForSku.value = img
}

const confirmSelectImage = () => {
  if (currentEditingSku.value && selectedImageForSku.value) {
    currentEditingSku.value.image = selectedImageForSku.value
    emitUpdate()
  }
  imageSelectDialog.value = false
}

// 促销设置
const openPromotionDialog = (sku: ProductSku) => {
  currentEditingSku.value = sku
  promotionForm.value = {
    promotion_price: sku.promotion_price ?? null,
    promotion_start: sku.promotion_start ? formatDateTimeLocal(sku.promotion_start) : '',
    promotion_end: sku.promotion_end ? formatDateTimeLocal(sku.promotion_end) : '',
    promotion_tag: sku.promotion_tag ?? ''
  }
  promotionDialog.value = true
}

const formatDateTimeLocal = (isoString: string): string => {
  if (!isoString) return ''
  try {
    const date = new Date(isoString)
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, '0')
    const day = String(date.getDate()).padStart(2, '0')
    const hours = String(date.getHours()).padStart(2, '0')
    const minutes = String(date.getMinutes()).padStart(2, '0')
    return `${year}-${month}-${day}T${hours}:${minutes}`
  } catch {
    return ''
  }
}

const applyPromotion = () => {
  if (currentEditingSku.value) {
    currentEditingSku.value.promotion_price = promotionForm.value.promotion_price || null
    currentEditingSku.value.promotion_start = promotionForm.value.promotion_start || null
    currentEditingSku.value.promotion_end = promotionForm.value.promotion_end || null
    currentEditingSku.value.promotion_tag = promotionForm.value.promotion_tag || null
    emitUpdate()
  }
  promotionDialog.value = false
}

const clearPromotion = () => {
  if (currentEditingSku.value) {
    currentEditingSku.value.promotion_price = null
    currentEditingSku.value.promotion_start = null
    currentEditingSku.value.promotion_end = null
    currentEditingSku.value.promotion_tag = null
    emitUpdate()
  }
  promotionDialog.value = false
}

// 判断促销是否生效
const isPromotionActive = (sku: ProductSku): boolean => {
  if (!sku.promotion_price) return false
  const now = new Date()
  if (sku.promotion_start && new Date(sku.promotion_start) > now) return false
  if (sku.promotion_end && new Date(sku.promotion_end) < now) return false
  return true
}

// 格式化促销时间（简短格式）
const formatPromotionTimeShort = (start: string | null, end: string | null): string => {
  const formatDate = (dateStr: string): string => {
    return `${parseInt(dateStr.slice(5, 7))}/${parseInt(dateStr.slice(8, 10))} ${dateStr.slice(11, 16)}`
  }
  
  if (start && end) {
    return `${formatDate(start)} ~ ${formatDate(end)}`
  } else if (start) {
    return `${formatDate(start)} 起`
  } else if (end) {
    return `${formatDate(end)} 止`
  }
  return ''
}

// 计算折扣率
const getDiscountRate = (sku: ProductSku): string | null => {
  if (!sku.promotion_price || !sku.price || sku.price <= 0) return null
  const rate = (sku.promotion_price / sku.price) * 10
  if (rate >= 10 || rate <= 0) return null
  return rate.toFixed(1)
}
</script>

<style scoped>
.spec-editor {
  /* 规格编辑器样式 */
}

.spec-option-item {
  padding: 12px;
  background: #f9f9f9;
  border-radius: 8px;
}

.cursor-pointer {
  cursor: pointer;
}

.border-primary {
  border-color: rgb(var(--v-theme-primary)) !important;
  border-width: 2px !important;
}

/* 促销设置单元格 */
.promotion-cell {
  cursor: pointer;
  padding: 6px 8px;
  border-radius: 6px;
  transition: background-color 0.2s;
  min-height: 40px;
  display: flex;
  align-items: center;
}

.promotion-cell:hover {
  background-color: rgba(var(--v-theme-primary), 0.08);
}

.promotion-info {
  display: flex;
  align-items: center;
  white-space: nowrap;
}

.promotion-time {
  font-size: 12px;
  color: #666;
  white-space: nowrap;
}

.promotion-empty {
  display: flex;
  align-items: center;
  gap: 4px;
}
</style>
