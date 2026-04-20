<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>{{ isEdit ? '编辑商品' : '添加商品' }}</h1>
          <p>{{ isEdit ? '修改商品信息' : '创建新的商品' }}</p>
        </div>
      </div>
    </div>

    <v-form ref="formRef" autocomplete="off" @submit.prevent="handleSubmit">
      <v-row>
        <v-col cols="12" lg="8">
          <v-card class="mb-4">
            <v-card-title>基本信息</v-card-title>
            <v-divider />
            <v-card-text>
              <v-text-field
                v-model="form.name"
                :rules="nameRules"
                label="商品名称"
                placeholder="请输入商品名称"
                class="mb-4"
                autocomplete="off"
              />

              <v-text-field
                v-model="form.title"
                :rules="titleRules"
                label="商品标题"
                placeholder="请输入商品标题（展示用）"
                class="mb-4"
                autocomplete="off"
              />

              <div class="text-subtitle-2 mb-2">商品描述</div>
              <RichTextEditor
                v-model="form.description"
                placeholder="请输入商品描述，支持图片上传..."
                :height="350"
              />
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>价格与库存</v-card-title>
            <v-divider />
            <v-card-text>
              <!-- 规格编辑器（必填） -->
              <SpecEditor
                v-model="specData"
                :product-images="form.images"
              />

              <!-- 规格汇总信息 -->
              <div v-if="specData.skus.length > 0" class="mt-4 pa-3 bg-grey-lighten-4 rounded">
                <div class="d-flex ga-6">
                  <div>
                    <div class="text-caption text-grey">价格区间</div>
                    <div class="text-body-1 font-weight-medium">
                      ¥{{ priceRangeSummary.min.toFixed(2) }} - ¥{{ priceRangeSummary.max.toFixed(2) }}
                    </div>
                  </div>
                  <div>
                    <div class="text-caption text-grey">总库存</div>
                    <div class="text-body-1 font-weight-medium">{{ totalStockSummary }}</div>
                  </div>
                  <div>
                    <div class="text-caption text-grey">SKU数量</div>
                    <div class="text-body-1 font-weight-medium">{{ specData.skus.length }}</div>
                  </div>
                </div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 分销规则 -->
          <v-card class="mb-4">
            <v-card-title>分销规则</v-card-title>
            <v-divider />
            <v-card-text>
              <v-switch
                v-model="distributionRule.enabled"
                label="启用分销"
                color="primary"
                hide-details
                class="mb-4"
              />

              <template v-if="distributionRule.enabled">
                <div class="text-subtitle-2 mb-3">推广佣金设置</div>
                <v-alert type="info" variant="tonal" class="mb-4" density="compact">
                  设置商品卖出时的总推广金额，该金额会根据分销层级向上分配给各级分销商
                </v-alert>
                <v-row>
                  <v-col cols="6">
                    <v-select
                      v-model="distributionRule.commission_type"
                      :items="commissionTypeOptions"
                      item-title="label"
                      item-value="value"
                      label="佣金类型"
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="distributionRule.commission_value"
                      :label="distributionRule.commission_type === 'fixed' ? '佣金金额 (元)' : '佣金比例 (%)'"
                      type="number"
                      min="0"
                      :max="distributionRule.commission_type === 'percent' ? 100 : undefined"
                    />
                  </v-col>
                </v-row>

                <div class="text-subtitle-2 mb-3">有效期（可选）</div>
                <v-row>
                  <v-col cols="6">
                    <v-text-field
                      v-model="distributionRule.start_at"
                      label="开始时间"
                      type="datetime-local"
                      clearable
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model="distributionRule.end_at"
                      label="结束时间"
                      type="datetime-local"
                      clearable
                    />
                  </v-col>
                </v-row>
              </template>
            </v-card-text>
          </v-card>

          <!-- 物流规则 -->
          <v-card class="mb-4">
            <v-card-title class="d-flex align-center">
              物流规则
              <v-spacer />
              <v-btn
                size="small"
                variant="text"
                color="primary"
                @click="copyShippingRule"
              >
                <v-icon start size="small">mdi-content-copy</v-icon>
                复制规则
              </v-btn>
              <v-btn
                size="small"
                variant="text"
                color="primary"
                @click="pasteShippingRule"
              >
                <v-icon start size="small">mdi-content-paste</v-icon>
                粘贴规则
              </v-btn>
            </v-card-title>
            <v-divider />
            <v-card-text>
              <v-switch
                v-model="shippingRule.enabled"
                label="启用物流规则"
                color="primary"
                hide-details
                class="mb-2"
              />
              <div class="text-caption text-grey mb-4">
                不启用表示全国包邮
              </div>

              <template v-if="shippingRule.enabled">
                <!-- 包邮条件 -->
                <div class="text-subtitle-2 mb-3">包邮条件</div>
                <v-row>
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="shippingRule.free_shipping_threshold"
                      label="包邮门槛 (元)"
                      type="number"
                      min="0"
                      step="0.01"
                      placeholder="留空表示无门槛包邮"
                      hint="订单金额达到此金额则包邮"
                      persistent-hint
                      clearable
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="shippingRule.default_shipping_fee"
                      label="默认运费 (元)"
                      type="number"
                      min="0"
                      step="0.01"
                      placeholder="留空或0表示包邮"
                      hint="未达到包邮门槛时的运费"
                      persistent-hint
                      clearable
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="shippingRule.items_per_fee"
                      label="每份运费包含件数"
                      type="number"
                      min="1"
                      step="1"
                      placeholder="留空表示不按件计费"
                      hint="如填2，买3件收2份运费，买5件收3份"
                      persistent-hint
                      clearable
                    />
                  </v-col>
                </v-row>
                <v-alert type="info" variant="tonal" class="mt-2 mb-4" density="compact">
                  <template v-if="shippingRule.free_shipping_threshold && shippingRule.default_shipping_fee">
                    满 {{ shippingRule.free_shipping_threshold }} 元包邮，否则 {{ shippingRule.default_shipping_fee }} 元运费<template v-if="shippingRule.items_per_fee">（每 {{ shippingRule.items_per_fee }} 件计一份运费）</template>
                  </template>
                  <template v-else-if="shippingRule.default_shipping_fee">
                    固定运费 {{ shippingRule.default_shipping_fee }} 元<template v-if="shippingRule.items_per_fee">（每 {{ shippingRule.items_per_fee }} 件计一份运费）</template>
                  </template>
                  <template v-else>
                    全国包邮（可设置特定省份不包邮）
                  </template>
                </v-alert>

                <!-- 不发货地区 -->
                <div class="text-subtitle-2 mb-3">不发货地区</div>
                <v-autocomplete
                  v-model="shippingRule.restricted_provinces"
                  :items="availableRestrictedProvinces"
                  label="选择不发货的省份"
                  multiple
                  chips
                  closable-chips
                  clearable
                  class="mb-4"
                />

                <!-- 不包邮地区 -->
                <div class="text-subtitle-2 mb-3">特定省份运费</div>
                <v-alert type="info" variant="tonal" class="mb-3" density="compact">
                  为特定省份设置单独的运费（优先级高于默认运费）
                </v-alert>
                
                <!-- 已添加的不包邮省份列表 -->
                <div v-if="nonFreeShippingList.length > 0" class="mb-3">
                  <v-chip
                    v-for="item in nonFreeShippingList"
                    :key="item.province"
                    class="mr-2 mb-2"
                    closable
                    @click:close="removeNonFreeShipping(item.province)"
                  >
                    {{ item.province }} ¥{{ item.fee }}
                  </v-chip>
                </div>
                
                <!-- 添加不包邮省份 -->
                <v-row align="center">
                  <v-col cols="6">
                    <v-autocomplete
                      v-model="newNonFreeProvinces"
                      :items="availableNonFreeProvinces"
                      label="选择省份（可多选）"
                      multiple
                      chips
                      closable-chips
                      clearable
                      hide-details
                    />
                  </v-col>
                  <v-col cols="4">
                    <v-text-field
                      v-model.number="newNonFreeFee"
                      label="运费 (元)"
                      type="number"
                      min="0"
                      step="0.01"
                      hide-details
                    />
                  </v-col>
                  <v-col cols="2">
                    <v-btn
                      color="primary"
                      variant="tonal"
                      :disabled="newNonFreeProvinces.length === 0 || !newNonFreeFee"
                      @click="addNonFreeShipping"
                    >
                      添加
                    </v-btn>
                  </v-col>
                </v-row>

                <!-- 物流备注 -->
                <div class="text-subtitle-2 mb-3 mt-4">物流备注</div>
                <v-textarea
                  v-model="shippingRule.remark"
                  label="物流规则说明"
                  placeholder="例如：部分地区暂时不可发货，具体请联系客服"
                  rows="2"
                  counter
                  maxlength="200"
                />
              </template>
            </v-card-text>
          </v-card>
        </v-col>

        <v-col cols="12" lg="4">
          <v-card class="mb-4">
            <v-card-title>发布状态</v-card-title>
            <v-divider />
            <v-card-text>
              <v-radio-group v-model="form.status" inline>
                <v-radio label="草稿" value="draft" />
              </v-radio-group>
              <div class="text-caption text-grey mt-2">
                保存后可在列表中点击「提审」提交审核，通过后商品将自动上架
              </div>
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>商品图片</v-card-title>
            <v-divider />
            <v-card-text>
              <ImageUploader
                v-model="form.images"
                :max-count="9"
                hint="最多上传 9 张图片，第一张为主图，可拖拽排序"
              />
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>排序</v-card-title>
            <v-divider />
            <v-card-text>
              <v-text-field
                v-model.number="form.sort_order"
                label="排序值"
                type="number"
                hint="数值越大越靠前"
                persistent-hint
                autocomplete="off"
              />
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>商品分类</v-card-title>
            <v-divider />
            <v-card-text>
              <v-autocomplete
                v-model="form.category_path"
                :items="categoryOptions"
                :loading="loadingCategories"
                item-title="label"
                item-value="path"
                label="选择分类"
                placeholder="请选择或搜索商品分类"
                clearable
                :filter="(item: any, queryText: string) => item.raw.path.toLowerCase().includes(queryText.toLowerCase()) || item.raw.name.toLowerCase().includes(queryText.toLowerCase())"
              >
                <template #selection="{ item }">
                  <span>{{ item.raw.path }}</span>
                </template>
                <template #item="{ item, props: itemProps }">
                  <v-list-item v-bind="itemProps">
                    <template #title>
                      <span>{{ item.raw.label }}</span>
                    </template>
                    <template #subtitle>
                      <span class="text-caption text-grey">{{ item.raw.path }}</span>
                    </template>
                  </v-list-item>
                </template>
              </v-autocomplete>
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>标签</v-card-title>
            <v-divider />
            <v-card-text>
              <v-combobox
                v-model="form.tags"
                label="商品标签"
                multiple
                chips
                closable-chips
                hint="输入后按回车添加标签"
                persistent-hint
              />
            </v-card-text>
          </v-card>

          <!-- 扩展信息 -->
          <v-card v-if="customFields.length > 0" class="mb-4">
            <v-card-title>
              扩展信息
              <span class="text-caption text-grey ml-2">（由商户自定义）</span>
            </v-card-title>
            <v-divider />
            <v-card-text>
              <template v-for="field in customFields" :key="field.name">
                <!-- 文本类型 -->
                <v-text-field
                  v-if="field.type === 'text'"
                  v-model="customFieldValues[field.name]"
                  :label="field.name"
                  :rules="field.required ? [v => !!v || `请输入${field.name}`] : []"
                  class="mb-3"
                />
                <!-- 数字类型 -->
                <v-text-field
                  v-else-if="field.type === 'number'"
                  v-model.number="customFieldValues[field.name]"
                  :label="field.name"
                  type="number"
                  :rules="field.required ? [v => v !== '' && v !== null && v !== undefined || `请输入${field.name}`] : []"
                  class="mb-3"
                />
                <!-- 选择类型 -->
                <v-combobox
                  v-else-if="field.type === 'select'"
                  v-model="(customFieldValues as any)[field.name]"
                  :label="field.name"
                  :items="field.options"
                  :rules="field.required ? [v => !!v || `请选择${field.name}`] : []"
                  clearable
                  class="mb-3"
                  hint="可从选项中选择，也可自行输入"
                />
              </template>
            </v-card-text>
          </v-card>
        </v-col>
      </v-row>

      <div class="d-flex justify-end mt-6 gap-3">
        <v-btn variant="outlined" size="large" @click="goBack">
          取消
        </v-btn>
        <v-btn
          type="submit"
          color="primary"
          size="large"
          :loading="saving"
        >
          {{ isEdit ? '保存修改' : '创建商品' }}
        </v-btn>
      </div>
    </v-form>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, toRaw } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { productApi, type CreateProductParams, type SpecOption, type ProductSku } from '@/api/products'
import { categoryApi, type CategoryTreeNode } from '@/api/categories'
import { getCustomFields, type CustomField } from '@/api/customFields'
import Breadcrumb from '@/components/Breadcrumb.vue'
import ImageUploader from '@/components/ImageUploader.vue'
import RichTextEditor from '@/components/RichTextEditor.vue'
import SpecEditor from '@/components/SpecEditor.vue'
import { useToastStore } from '@/stores/toast'
import { CHINA_PROVINCES } from '@/utils/provinces'

const route = useRoute()
const toast = useToastStore()
const router = useRouter()

const isEdit = computed(() => !!route.params.id)

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商品管理', to: { name: 'products' } },
  { title: isEdit.value ? '编辑商品' : '添加商品', disabled: true },
])

const formRef = ref()
const saving = ref()
const loadingCategories = ref(false)

// 分类选项（平铺带缩进）
interface CategoryOption {
  path: string
  name: string
  label: string  // 带缩进的显示名称
  level: number
}
const categoryOptions = ref<CategoryOption[]>([])

// 自定义字段
const customFields = ref<CustomField[]>([])
const customFieldValues = ref<Record<string, string | number>>({})

// 分销佣金类型选项
const commissionTypeOptions = [
  { value: 'fixed', label: '固定金额' },
  { value: 'percent', label: '百分比' },
]

// 分销规则
const distributionRule = ref({
  enabled: false,
  commission_type: 'percent' as 'fixed' | 'percent',
  commission_value: 10,
  start_at: null as string | null,
  end_at: null as string | null,
})

// 物流规则
const shippingRule = ref({
  enabled: false,
  free_shipping_threshold: null as number | null, // 包邮门槛（满多少元包邮）
  default_shipping_fee: null as number | null, // 默认运费（不满包邮门槛时）
  items_per_fee: null as number | null, // 每份运费包含件数
  restricted_provinces: [] as string[],
  non_free_shipping: {} as Record<string, number>,
  remark: '',
})

// 添加不包邮省份的临时状态
const newNonFreeProvinces = ref<string[]>([])
const newNonFreeFee = ref<number | null>(null)

// 不包邮省份列表（用于展示）
const nonFreeShippingList = computed(() => {
  return Object.entries(shippingRule.value.non_free_shipping).map(([province, fee]) => ({
    province,
    fee,
  }))
})

// 可选的不发货省份（排除已选的不包邮省份）
const availableRestrictedProvinces = computed(() => {
  const nonFreeProvinces = Object.keys(shippingRule.value.non_free_shipping)
  return CHINA_PROVINCES.filter(p => !nonFreeProvinces.includes(p))
})

// 可选的不包邮省份（排除不发货和已选不包邮的省份）
const availableNonFreeProvinces = computed(() => {
  const restricted = shippingRule.value.restricted_provinces
  const alreadySet = Object.keys(shippingRule.value.non_free_shipping)
  return CHINA_PROVINCES.filter(p => !restricted.includes(p) && !alreadySet.includes(p))
})

// 添加不包邮省份
const addNonFreeShipping = () => {
  if (newNonFreeProvinces.value.length > 0 && newNonFreeFee.value && newNonFreeFee.value > 0) {
    // 为所有选中的省份设置相同的运费
    newNonFreeProvinces.value.forEach(province => {
      shippingRule.value.non_free_shipping[province] = newNonFreeFee.value!
    })
    newNonFreeProvinces.value = []
    newNonFreeFee.value = null
  }
}

// 移除不包邮省份
const removeNonFreeShipping = (province: string) => {
  delete shippingRule.value.non_free_shipping[province]
}

// 复制物流规则到剪切板
const copyShippingRule = async () => {
  try {
    // 使用 toRaw 获取纯对象，避免响应式代理问题
    const rawRule = toRaw(shippingRule.value)
    const ruleData = JSON.stringify({
      enabled: rawRule.enabled,
      free_shipping_threshold: rawRule.free_shipping_threshold,
      default_shipping_fee: rawRule.default_shipping_fee,
      items_per_fee: rawRule.items_per_fee,
      restricted_provinces: [...rawRule.restricted_provinces],
      non_free_shipping: { ...rawRule.non_free_shipping },
      remark: rawRule.remark,
    }, null, 2)
    await navigator.clipboard.writeText(ruleData)
    toast.success('物流规则已复制到剪切板')
  } catch (err) {
    console.error('复制物流规则失败:', err)
    toast.error('复制失败，请检查浏览器权限')
  }
}

// 从剪切板粘贴物流规则
const pasteShippingRule = async () => {
  try {
    const clipText = await navigator.clipboard.readText()
    const ruleData = JSON.parse(clipText)
    
    // 验证数据结构
    if (typeof ruleData !== 'object' || ruleData === null) {
      toast.error('剪切板内容格式无效')
      return
    }
    
    // 整体替换 shippingRule 以确保响应式更新
    shippingRule.value = {
      enabled: typeof ruleData.enabled === 'boolean' ? ruleData.enabled : false,
      free_shipping_threshold: ruleData.free_shipping_threshold ?? null,
      default_shipping_fee: ruleData.default_shipping_fee ?? null,
      items_per_fee: ruleData.items_per_fee ?? null,
      restricted_provinces: Array.isArray(ruleData.restricted_provinces) ? [...ruleData.restricted_provinces] : [],
      non_free_shipping: ruleData.non_free_shipping && typeof ruleData.non_free_shipping === 'object' 
        ? { ...ruleData.non_free_shipping } 
        : {},
      remark: typeof ruleData.remark === 'string' ? ruleData.remark : '',
    }
    
    toast.success('物流规则已从剪切板粘贴')
  } catch (err) {
    console.error('粘贴物流规则失败:', err)
    toast.error('粘贴失败，剪切板内容不是有效的物流规则')
  }
}

// 加载商户自定义字段配置
const loadCustomFields = async () => {
  try {
    const response = await getCustomFields()
    customFields.value = response.data.data.custom_fields || []
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}


const form = ref({
  name: '',
  title: '',
  description: '',
  category_path: '',
  sort_order: 0,
  tags: [] as string[],
  images: [] as string[],
  status: 'draft',
})

// 规格数据
const specData = ref<{
  specOptions: SpecOption[]
  skus: ProductSku[]
}>({
  specOptions: [],
  skus: []
})

// 价格区间汇总
const priceRangeSummary = computed(() => {
  if (specData.value.skus.length === 0) {
    return { min: 0, max: 0 }
  }
  const prices = specData.value.skus.map(s => s.price || 0)
  return { min: Math.min(...prices), max: Math.max(...prices) }
})

// 总库存汇总
const totalStockSummary = computed(() => {
  if (specData.value.skus.length === 0) {
    return 0
  }
  return specData.value.skus.reduce((sum, s) => sum + (s.stock || 0), 0)
})

const nameRules = [
  (v: string) => !!v || '请输入商品名称',
  (v: string) => v.length <= 100 || '商品名称不能超过100个字符',
]

const titleRules = [
  (v: string) => !!v || '请输入商品标题',
  (v: string) => v.length <= 200 || '商品标题不能超过200个字符',
]

const goBack = () => {
  router.push('/products')
}

// 格式化日期时间为 datetime-local 输入格式
const formatDateTimeLocal = (isoString: string) => {
  const date = new Date(isoString)
  const year = date.getFullYear()
  const month = String(date.getMonth() + 1).padStart(2, '0')
  const day = String(date.getDate()).padStart(2, '0')
  const hours = String(date.getHours()).padStart(2, '0')
  const minutes = String(date.getMinutes()).padStart(2, '0')
  return `${year}-${month}-${day}T${hours}:${minutes}`
}

const loadProduct = async () => {
  const id = route.params.id as string
  if (!id) return

  try {
    const response = await productApi.get(id)
    const product = response.data.data.product
    form.value = {
      name: product.name,
      title: product.title,
      description: product.description || '',
      category_path: product.category_path || '',
      sort_order: product.sort_order,
      tags: product.tags || [],
      images: product.images || [],
      status: 'draft', // 编辑后始终为草稿状态
    }
    // 加载规格数据
    specData.value = {
      specOptions: product.spec_options || [],
      skus: product.skus || []
    }
    // 加载自定义字段值
    customFieldValues.value = product.custom_field_values || {}
    // 加载分销规则
    if (product.distribution_rule) {
      distributionRule.value = {
        enabled: product.distribution_rule.enabled,
        commission_type: product.distribution_rule.commission_type,
        commission_value: product.distribution_rule.commission_value,
        start_at: product.distribution_rule.start_at ? formatDateTimeLocal(product.distribution_rule.start_at) : null,
        end_at: product.distribution_rule.end_at ? formatDateTimeLocal(product.distribution_rule.end_at) : null,
      }
    }
    // 加载物流规则
    if (product.shipping_rule && Object.keys(product.shipping_rule).length > 0) {
      shippingRule.value = {
        enabled: product.shipping_rule.enabled || false,
        free_shipping_threshold: product.shipping_rule.free_shipping_threshold ?? null,
        default_shipping_fee: product.shipping_rule.default_shipping_fee ?? null,
        items_per_fee: product.shipping_rule.items_per_fee ?? null,
        restricted_provinces: product.shipping_rule.restricted_provinces || [],
        non_free_shipping: product.shipping_rule.non_free_shipping || {},
        remark: product.shipping_rule.remark || '',
      }
    }
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleSubmit = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  // 验证规格数据（规格是必须的）
  if (specData.value.specOptions.length === 0 || specData.value.skus.length === 0) {
    toast.error('请配置规格选项和SKU')
    return
  }
  // 检查是否有未设置价格的SKU
  const invalidSku = specData.value.skus.find(s => !s.price || s.price <= 0)
  if (invalidSku) {
    toast.error('请为所有SKU设置有效价格')
    return
  }

  // 验证物流规则：设置了包邮门槛时，必须填写默认运费
  if (shippingRule.value.enabled && shippingRule.value.free_shipping_threshold && !shippingRule.value.default_shipping_fee) {
    toast.error('设置了包邮门槛时，必须填写默认运费')
    return
  }

  saving.value = true
  try {
    // 合并规格数据、自定义字段、分销规则和物流规则
    const submitData: CreateProductParams = {
      ...form.value,
      spec_options: specData.value.specOptions,
      skus: specData.value.skus,
      custom_field_values: customFieldValues.value,
      distribution_rule: distributionRule.value.enabled ? {
        enabled: distributionRule.value.enabled,
        commission_type: distributionRule.value.commission_type,
        commission_value: distributionRule.value.commission_value,
        start_at: distributionRule.value.start_at || null,
        end_at: distributionRule.value.end_at || null,
      } : null,
      shipping_rule: shippingRule.value.enabled ? {
        enabled: true,
        free_shipping_threshold: shippingRule.value.free_shipping_threshold || null,
        default_shipping_fee: shippingRule.value.default_shipping_fee || null,
        items_per_fee: shippingRule.value.items_per_fee || null,
        restricted_provinces: shippingRule.value.restricted_provinces,
        non_free_shipping: shippingRule.value.non_free_shipping,
        remark: shippingRule.value.remark,
      } : { enabled: false }
    }

    if (isEdit.value) {
      await productApi.update(route.params.id as string, submitData)
      toast.success('商品更新成功')
    } else {
      await productApi.create(submitData)
      toast.success('商品创建成功')
    }
    setTimeout(() => {
      router.push('/products')
    }, 500)
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    saving.value = false
  }
}

// 加载分类列表（树形结构并平铺）
const loadCategories = async () => {
  loadingCategories.value = true
  try {
    const response = await categoryApi.tree()
    const tree: CategoryTreeNode[] = response.data.data.categories || []
    // 递归平铺树形数据，保留层级缩进
    const flattenTree = (nodes: CategoryTreeNode[], result: CategoryOption[] = []): CategoryOption[] => {
      nodes.forEach((node) => {
        const indent = '　'.repeat(node.level - 1) // 使用全角空格缩进
        result.push({
          path: node.path,
          name: node.name,
          label: indent + node.name,
          level: node.level
        })
        if (node.children && node.children.length > 0) {
          flattenTree(node.children, result)
        }
      })
      return result
    }
    categoryOptions.value = flattenTree(tree)
  } catch {
    // 错误已由 API 拦截器统一处理
  } finally {
    loadingCategories.value = false
  }
}

onMounted(() => {
  loadCategories()
  loadCustomFields()
  if (isEdit.value) {
    loadProduct()
  }
})
</script>

<style scoped>
.gap-3 {
  gap: 12px;
}
</style>
