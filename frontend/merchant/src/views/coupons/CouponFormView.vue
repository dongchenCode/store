<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>{{ isEdit ? '编辑优惠券' : '创建优惠券' }}</h1>
          <p>{{ isEdit ? '修改优惠券信息' : '创建新的优惠券活动' }}</p>
        </div>
        <v-btn variant="text" prepend-icon="mdi-arrow-left" :to="{ name: 'coupons' }">
          返回列表
        </v-btn>
      </div>
    </div>

    <v-form ref="formRef" @submit.prevent="handleSubmit">
      <v-row>
        <!-- 左侧：基本信息 -->
        <v-col cols="12" md="8">
          <!-- 基本信息 -->
          <v-card variant="outlined" class="mb-4">
            <v-card-title class="text-subtitle-1 font-weight-medium">基本信息</v-card-title>
            <v-card-text>
              <v-text-field
                v-model="form.name"
                label="优惠券名称"
                placeholder="如：新用户专享满100减20"
                :rules="[v => !!v || '请输入优惠券名称']"
                variant="outlined"
                density="comfortable"
              />
              <v-textarea
                v-model="form.description"
                label="优惠券描述"
                placeholder="优惠券使用说明（可选）"
                variant="outlined"
                density="comfortable"
                rows="2"
                auto-grow
              />
            </v-card-text>
          </v-card>

          <!-- 优惠类型 -->
          <v-card variant="outlined" class="mb-4">
            <v-card-title class="text-subtitle-1 font-weight-medium">优惠类型</v-card-title>
            <v-card-text>
              <v-radio-group v-model="form.coupon_type" inline>
                <v-radio
                  v-for="opt in couponTypeOptions"
                  :key="opt.value"
                  :label="opt.title"
                  :value="opt.value"
                />
              </v-radio-group>

              <v-row dense class="mt-2">
                <!-- 满减券 / 立减券 / 运费券 -->
                <template v-if="['amount_off', 'fixed_amount', 'shipping_free'].includes(form.coupon_type)">
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="form.discount_amount"
                      label="优惠金额"
                      type="number"
                      prefix="¥"
                      :rules="[v => v > 0 || '请输入优惠金额']"
                      variant="outlined"
                      density="comfortable"
                    />
                  </v-col>
                </template>

                <!-- 折扣券 -->
                <template v-if="form.coupon_type === 'percentage_off'">
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="form.discount_rate"
                      label="折扣"
                      type="number"
                      suffix="折"
                      hint="如 8.5 表示打8.5折"
                      persistent-hint
                      :rules="[v => v > 0 && v < 10 || '请输入0-10之间的数字']"
                      variant="outlined"
                      density="comfortable"
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="form.max_discount"
                      label="最高优惠"
                      type="number"
                      prefix="¥"
                      hint="折扣上限（可选）"
                      persistent-hint
                      variant="outlined"
                      density="comfortable"
                    />
                  </v-col>
                </template>

                <!-- 使用门槛 -->
                <v-col cols="6" v-if="form.coupon_type !== 'fixed_amount'">
                  <v-text-field
                    v-model.number="form.min_amount"
                    label="最低消费金额"
                    type="number"
                    prefix="¥"
                    hint="0 表示无门槛"
                    persistent-hint
                    variant="outlined"
                    density="comfortable"
                  />
                </v-col>
              </v-row>
            </v-card-text>
          </v-card>

          <!-- 使用范围 -->
          <v-card variant="outlined" class="mb-4">
            <v-card-title class="text-subtitle-1 font-weight-medium">使用范围</v-card-title>
            <v-card-text>
              <v-radio-group v-model="form.scope_type" inline>
                <v-radio
                  v-for="opt in scopeTypeOptions"
                  :key="opt.value"
                  :label="opt.title"
                  :value="opt.value"
                />
              </v-radio-group>

              <!-- 指定品类 -->
              <div v-if="form.scope_type === 'category'" class="mt-4">
                <v-select
                  v-model="scopeCategories"
                  :items="categoryOptions"
                  item-title="label"
                  item-value="path"
                  label="选择品类"
                  multiple
                  chips
                  closable-chips
                  :loading="loadingCategories"
                  variant="outlined"
                  density="comfortable"
                  return-object
                  hint="可多选"
                  persistent-hint
                >
                  <template #item="{ item, props }">
                    <v-list-item v-bind="props">
                      <template #prepend>
                        <v-checkbox-btn :model-value="scopeCategories.some(c => c.path === item.raw.path)" />
                      </template>
                      <template #title>
                        <span>{{ item.raw.label }}</span>
                      </template>
                      <template #subtitle>
                        <span class="text-caption text-grey">{{ item.raw.path }}</span>
                      </template>
                      <template #append>
                        <v-chip size="x-small" variant="tonal">{{ item.raw.products_count }} 商品</v-chip>
                      </template>
                    </v-list-item>
                  </template>
                  <template #chip="{ item }">
                    <v-chip size="small" closable @click:close="removeCategory(item.raw.path)">
                      {{ item.raw.path }}
                    </v-chip>
                  </template>
                </v-select>
              </div>

              <!-- 指定商品 -->
              <div v-if="form.scope_type === 'specific_products'" class="mt-4">
                <v-autocomplete
                  v-model="scopeProducts"
                  :items="productOptions"
                  item-title="label"
                  item-value="value"
                  label="搜索并选择商品"
                  multiple
                  chips
                  closable-chips
                  :loading="loadingProducts"
                  v-model:search="productSearch"
                  @update:search="onProductSearch"
                  @update:model-value="onProductSelect"
                  variant="outlined"
                  density="comfortable"
                  hint="输入商品名称搜索，支持多选"
                  persistent-hint
                  no-data-text="输入关键词搜索商品"
                />
              </div>
            </v-card-text>
          </v-card>

          <!-- 有效期 -->
          <v-card variant="outlined" class="mb-4">
            <v-card-title class="text-subtitle-1 font-weight-medium">有效期</v-card-title>
            <v-card-text>
              <v-radio-group v-model="form.validity_type" inline>
                <v-radio
                  v-for="opt in validityTypeOptions"
                  :key="opt.value"
                  :label="opt.title"
                  :value="opt.value"
                />
              </v-radio-group>

              <v-row dense class="mt-2">
                <!-- 固定时间段 -->
                <template v-if="form.validity_type === 'fixed_period'">
                  <v-col cols="6">
                    <v-text-field
                      v-model="form.valid_from"
                      label="开始时间"
                      type="datetime-local"
                      :rules="[v => !!v || '请选择开始时间']"
                      variant="outlined"
                      density="comfortable"
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model="form.valid_until"
                      label="结束时间"
                      type="datetime-local"
                      :rules="[v => !!v || '请选择结束时间']"
                      variant="outlined"
                      density="comfortable"
                    />
                  </v-col>
                </template>

                <!-- 领取后N天 -->
                <v-col cols="6" v-if="form.validity_type === 'relative_days'">
                  <v-text-field
                    v-model.number="form.valid_days"
                    label="有效天数"
                    type="number"
                    suffix="天"
                    :rules="[v => v > 0 || '请输入有效天数']"
                    variant="outlined"
                    density="comfortable"
                  />
                </v-col>
              </v-row>
            </v-card-text>
          </v-card>
        </v-col>

        <!-- 右侧：发放设置 -->
        <v-col cols="12" md="4">
          <v-card variant="outlined" class="mb-4">
            <v-card-title class="text-subtitle-1 font-weight-medium">发放设置</v-card-title>
            <v-card-text>
              <v-text-field
                v-model.number="form.total_quantity"
                label="发放总量"
                type="number"
                hint="留空表示不限量"
                persistent-hint
                variant="outlined"
                density="comfortable"
              />
              <v-text-field
                v-model.number="form.per_user_limit"
                label="每人限领"
                type="number"
                suffix="张"
                hint="留空表示不限制"
                persistent-hint
                variant="outlined"
                density="comfortable"
                class="mt-4"
              />
              <v-select
                v-model="form.scene"
                :items="sceneOptions"
                item-value="value"
                item-title="title"
                label="使用场景"
                variant="outlined"
                density="comfortable"
                class="mt-4"
              >
                <template #item="{ props, item }">
                  <v-list-item v-bind="props">
                    <template #subtitle>
                      {{ item.raw.description }}
                    </template>
                  </v-list-item>
                </template>
              </v-select>
              <v-switch
                v-model="form.stackable"
                label="可与其他券叠加使用"
                color="primary"
                hide-details
                class="mt-4"
              />
            </v-card-text>
          </v-card>

          <!-- 预览 -->
          <v-card variant="outlined" class="mb-4">
            <v-card-title class="text-subtitle-1 font-weight-medium">优惠券预览</v-card-title>
            <v-card-text>
              <div class="coupon-preview pa-4 rounded-lg">
                <div class="d-flex align-center">
                  <div class="coupon-value text-h4 font-weight-bold text-primary">
                    {{ previewDiscount }}
                  </div>
                  <div class="ml-4">
                    <div class="font-weight-medium">{{ form.name || '优惠券名称' }}</div>
                    <div class="text-caption text-grey">{{ previewCondition }}</div>
                  </div>
                </div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 提交按钮 -->
          <v-btn
            color="primary"
            size="large"
            block
            :loading="submitting"
            type="submit"
          >
            {{ isEdit ? '保存修改' : '创建优惠券' }}
          </v-btn>
        </v-col>
      </v-row>
    </v-form>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { debounce } from 'lodash-es'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'
import {
  getCoupon,
  createCoupon,
  updateCoupon,
  couponTypeOptions,
  scopeTypeOptions,
  validityTypeOptions,
  sceneOptions,
  type CouponRequest,
} from '@/api/coupons'
import categoryApi from '@/api/categories'
import { productApi, type Product } from '@/api/products'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()

const isEdit = computed(() => !!route.params.id)

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '优惠券管理', to: { name: 'coupons' } },
  { title: isEdit.value ? '编辑优惠券' : '创建优惠券' }
])
const formRef = ref()
const submitting = ref(false)

// 表单数据
const form = ref<CouponRequest>({
  name: '',
  description: '',
  coupon_type: 'amount_off',
  discount_amount: null,
  discount_rate: null,
  min_amount: 0,
  max_discount: null,
  scope_type: 'all_products',
  scope_data: {},
  total_quantity: null,
  per_user_limit: 1,
  validity_type: 'fixed_period',
  valid_from: null,
  valid_until: null,
  valid_days: null,
  scene: 'general',
  stackable: false,
})

// 范围数据
interface CategoryNode {
  id: string
  name: string
  path: string
  label: string
  level: number
  products_count: number
  children?: CategoryNode[]
}
const scopeCategories = ref<CategoryNode[]>([])
const scopeProducts = ref<string[]>([])

// 品类选项（平铺列表）
const loadingCategories = ref(false)
const categoryOptions = ref<CategoryNode[]>([])
const categoryMap = ref<Map<string, CategoryNode>>(new Map())

// 商品选项
const loadingProducts = ref(false)
const productSearch = ref('')
const productOptions = ref<{ label: string; value: string }[]>([])
const productMap = ref<Map<string, Product>>(new Map())

// 加载品类（平铺列表）
const loadCategories = async () => {
  loadingCategories.value = true
  try {
    const { data } = await categoryApi.tree()
    const tree = data.data.categories || []
    // 递归平铺树形数据，保留层级缩进
    const flattenTree = (nodes: any[], result: CategoryNode[] = []): CategoryNode[] => {
      nodes.forEach((node) => {
        const indent = '　'.repeat(node.level - 1) // 使用全角空格缩进
        result.push({
          ...node,
          label: indent + node.name
        })
        categoryMap.value.set(node.path, { ...node, label: indent + node.name })
        if (node.children && node.children.length > 0) {
          flattenTree(node.children, result)
        }
      })
      return result
    }
    categoryOptions.value = flattenTree(tree)
  } catch (error) {
    console.error('加载品类失败:', error)
  } finally {
    loadingCategories.value = false
  }
}

// 移除品类
const removeCategory = (path: string) => {
  scopeCategories.value = scopeCategories.value.filter(c => c.path !== path)
}

// 搜索商品
const searchProducts = async (keyword: string) => {
  if (!keyword || keyword.length < 1) {
    return
  }
  loadingProducts.value = true
  try {
    const { data } = await productApi.list({ keyword, per_page: 20 })
    const products: Product[] = data.data.products || []
    // 合并现有选项，避免已选商品丢失
    const existingOptions = productOptions.value.filter(opt => 
      scopeProducts.value.includes(opt.value)
    )
    const newOptions = products.map((prod: Product) => ({
      label: `${prod.name} - ${prod.title || ''}`.trim(),
      value: prod.id
    }))
    // 去重合并
    const allOptions = [...existingOptions]
    newOptions.forEach((opt: { label: string; value: string }) => {
      if (!allOptions.find(o => o.value === opt.value)) {
        allOptions.push(opt)
      }
    })
    productOptions.value = allOptions
    products.forEach((prod: Product) => {
      productMap.value.set(prod.id, prod)
    })
  } catch (error) {
    console.error('搜索商品失败:', error)
  } finally {
    loadingProducts.value = false
  }
}

const onProductSearch = debounce((keyword: string) => {
  searchProducts(keyword)
}, 300)

// 选择商品后清空搜索框
const onProductSelect = () => {
  // 延迟清空搜索框，确保选择完成
  setTimeout(() => {
    productSearch.value = ''
  }, 100)
}

const removeProduct = (productId: string) => {
  scopeProducts.value = scopeProducts.value.filter(id => id !== productId)
}

const getProductName = (productId: string) => {
  const product = productMap.value.get(productId)
  if (product) {
    return product.name
  }
  return productId
}

// 预览
const previewDiscount = computed(() => {
  switch (form.value.coupon_type) {
    case 'amount_off':
    case 'fixed_amount':
    case 'shipping_free':
      return form.value.discount_amount ? `¥${form.value.discount_amount}` : '¥0'
    case 'percentage_off':
      return form.value.discount_rate ? `${form.value.discount_rate}折` : '0折'
    default:
      return '-'
  }
})

const previewCondition = computed(() => {
  if (form.value.coupon_type === 'fixed_amount') {
    return '无门槛'
  }
  if (!form.value.min_amount || form.value.min_amount <= 0) {
    return '无门槛'
  }
  return `满¥${form.value.min_amount}可用`
})

// 加载数据
const loadCoupon = async () => {
  if (!isEdit.value) return
  
  try {
    const { data } = await getCoupon(Number(route.params.id))
    const coupon = data.data.coupon
    
    form.value = {
      name: coupon.name,
      description: coupon.description || '',
      coupon_type: coupon.coupon_type,
      discount_amount: coupon.discount_amount,
      discount_rate: coupon.discount_rate,
      min_amount: coupon.min_amount,
      max_discount: coupon.max_discount,
      scope_type: coupon.scope_type,
      scope_data: coupon.scope_data || {},
      total_quantity: coupon.total_quantity,
      per_user_limit: coupon.per_user_limit,
      validity_type: coupon.validity_type,
      valid_from: coupon.valid_from ? coupon.valid_from.slice(0, 16) : null,
      valid_until: coupon.valid_until ? coupon.valid_until.slice(0, 16) : null,
      valid_days: coupon.valid_days,
      scene: coupon.scene || 'general',
      stackable: coupon.stackable,
    }
    
    // 加载已选择的品类（将路径转换为对象）
    const categoryPaths: string[] = coupon.scope_data?.category_paths || []
    scopeCategories.value = categoryPaths
      .map((path: string) => categoryMap.value.get(path))
      .filter((c): c is CategoryNode => c !== undefined)
    
    scopeProducts.value = coupon.scope_data?.product_ids || []
    
    // 加载已选择的商品信息
    if (scopeProducts.value.length > 0) {
      await loadSelectedProducts()
    }
  } catch (error: any) {
    toast.error(error.response?.data?.message || '加载失败')
    router.back()
  }
}

// 加载已选择的商品信息
const loadSelectedProducts = async () => {
  for (const productId of scopeProducts.value) {
    try {
      const { data } = await productApi.get(productId)
      const product = data.data.product
      productMap.value.set(product.id, product)
      // 添加到选项中
      if (!productOptions.value.find(opt => opt.value === product.id)) {
        productOptions.value.push({
          label: `${product.name} - ${product.title || ''}`.trim(),
          value: product.id
        })
      }
    } catch (error) {
      console.error('加载商品信息失败:', productId, error)
    }
  }
}

onMounted(async () => {
  // 加载品类列表
  await loadCategories()
  // 加载优惠券数据（编辑模式）
  await loadCoupon()
})

// 提交
const handleSubmit = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  // 构建范围数据
  if (form.value.scope_type === 'category') {
    // 从对象数组中提取路径字符串
    const categoryPaths = scopeCategories.value.map(c => c.path)
    form.value.scope_data = { category_paths: categoryPaths }
  } else if (form.value.scope_type === 'specific_products') {
    form.value.scope_data = { product_ids: scopeProducts.value }
  } else {
    form.value.scope_data = {}
  }

  submitting.value = true
  try {
    if (isEdit.value) {
      await updateCoupon(Number(route.params.id), form.value)
      toast.success('优惠券已更新')
    } else {
      await createCoupon(form.value)
      toast.success('优惠券已创建')
    }
    router.push({ name: 'coupons' })
  } catch (error: any) {
    toast.error(error.response?.data?.message || '操作失败')
  } finally {
    submitting.value = false
  }
}
</script>

<style scoped>
.page-container {
  padding: 24px;
}

.page-header {
  margin-bottom: 24px;
}

.page-header h1 {
  font-size: 1.5rem;
  font-weight: 500;
  margin: 0;
}

.page-header p {
  color: #757575;
  margin: 4px 0 0;
  font-size: 0.875rem;
}

.coupon-preview {
  background: linear-gradient(135deg, #fff5f5 0%, #fff 100%);
  border: 1px dashed #ffcdd2;
}
</style>
