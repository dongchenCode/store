<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>商品预览</h1>
          <p v-if="product">商品ID：{{ product.id }}</p>
        </div>
      </div>
    </div>

    <template v-if="product">
      <v-row>
        <v-col cols="12" md="8">
          <!-- 基本信息 -->
          <v-card class="mb-4">
            <v-card-text class="pa-6">
              <h1 class="text-h5 font-weight-bold mb-2">{{ product.title }}</h1>
              <p class="text-body-2 text-grey mb-4">{{ product.name }}</p>

              <div class="d-flex align-center mb-4">
                <!-- 显示价格区间 -->
                <span class="text-h4 font-weight-bold text-error">
                  ¥{{ (product.min_effective_price ?? product.price_range.min).toFixed(2) }}
                  <template v-if="!product.on_promotion && product.price_range.min !== product.price_range.max">
                    ~ ¥{{ product.price_range.max.toFixed(2) }}
                  </template>
                </span>
                <span v-if="product.on_promotion" class="ml-3 text-h6 text-grey text-decoration-line-through">
                  ¥{{ product.price_range.min.toFixed(2) }}
                </span>
                <v-chip v-if="product.on_promotion" color="error" size="small" class="ml-3">促销中</v-chip>
              </div>

              <v-divider class="my-4" />

              <v-row>
                <v-col cols="6" md="3">
                  <div class="text-caption text-grey">库存</div>
                  <div class="text-body-1 font-weight-medium">
                    {{ product.stock }}
                  </div>
                </v-col>
                <v-col cols="6" md="3">
                  <div class="text-caption text-grey">销量</div>
                  <div class="text-body-1 font-weight-medium">{{ product.sales_count }}</div>
                </v-col>
                <v-col cols="6" md="3">
                  <div class="text-caption text-grey">分类</div>
                  <div class="text-body-1 font-weight-medium">{{ product.category_path || '-' }}</div>
                </v-col>
                <v-col cols="6" md="3">
                  <div class="text-caption text-grey">排序</div>
                  <div class="text-body-1 font-weight-medium">{{ product.sort_order }}</div>
                </v-col>
              </v-row>
            </v-card-text>
          </v-card>

          <!-- 规格信息 -->
          <v-card v-if="product.spec_options?.length" class="mb-4">
            <v-card-title>规格信息</v-card-title>
            <v-divider />
            <v-card-text class="pa-6">
              <!-- 规格选项展示 -->
              <div class="mb-4">
                <div
                  v-for="(option, index) in product.spec_options"
                  :key="index"
                  class="mb-3"
                >
                  <div class="text-caption text-grey mb-1">{{ option.name }}</div>
                  <div class="d-flex flex-wrap ga-2">
                    <v-chip
                      v-for="value in option.values"
                      :key="value"
                      size="small"
                      variant="outlined"
                    >
                      {{ value }}
                    </v-chip>
                  </div>
                </div>
              </div>

              <v-divider class="mb-4" />

              <!-- SKU 列表表格 -->
              <div class="text-subtitle-2 mb-2">SKU 明细 ({{ product.skus?.length || 0 }})</div>
              <v-table density="compact">
                <thead>
                  <tr>
                    <th>规格</th>
                    <th class="text-right">价格</th>
                    <th v-if="hasOriginalPrice" class="text-right">原价</th>
                    <th class="text-right">促销价</th>
                    <th class="text-right">库存</th>
                    <th v-if="hasSkuImages" class="text-center">图片</th>
                    <th class="text-center">状态</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="sku in product.skus" :key="sku.id">
                    <td>
                      <div class="d-flex flex-wrap ga-2 py-1">
                        <v-chip
                          v-for="(value, key) in sku.specs"
                          :key="key"
                          size="x-small"
                          variant="tonal"
                        >
                          {{ key }}: {{ value }}
                        </v-chip>
                      </div>
                    </td>
                    <td class="text-right text-error font-weight-medium">
                      ¥{{ sku.price.toFixed(2) }}
                    </td>
                    <td v-if="hasOriginalPrice" class="text-right text-grey">
                      {{ sku.original_price ? `¥${sku.original_price.toFixed(2)}` : '-' }}
                    </td>
                    <td class="text-right">
                      <template v-if="sku.promotion_price">
                        <span class="text-error font-weight-medium">¥{{ Number(sku.promotion_price).toFixed(2) }}</span>
                        <div v-if="sku.discount_rate" class="text-caption text-grey">{{ sku.discount_rate }}折</div>
                      </template>
                      <span v-else class="text-grey">-</span>
                    </td>
                    <td class="text-right">{{ sku.stock }}</td>
                    <td v-if="hasSkuImages" class="text-center">
                      <v-avatar v-if="sku.image" size="32" rounded>
                        <v-img :src="sku.image" />
                      </v-avatar>
                      <span v-else class="text-grey">-</span>
                    </td>
                    <td class="text-center" style="vertical-align: middle;">
                      <template v-if="sku.promotion_price">
                        <div class="d-flex flex-column align-center py-1">
                          <v-chip v-if="sku.on_promotion" color="error" size="x-small">{{ sku.promotion_tag || '促销中' }}</v-chip>
                          <v-chip v-else color="grey" size="x-small" variant="outlined">未生效</v-chip>
                          <div v-if="sku.promotion_start || sku.promotion_end" class="text-caption text-grey mt-1" style="white-space: nowrap; line-height: 1.2;">
                            {{ formatPromotionTime(sku.promotion_start, sku.promotion_end) }}
                          </div>
                        </div>
                      </template>
                      <span v-else class="text-grey">-</span>
                    </td>
                  </tr>
                </tbody>
              </v-table>
            </v-card-text>
          </v-card>

          <!-- 商品描述 -->
          <v-card>
            <v-card-title>商品描述</v-card-title>
            <v-divider />
            <v-card-text class="pa-6">
              <RichTextViewer
                v-if="product.description"
                :content="product.description"
              />
              <div v-else class="text-grey">暂无描述</div>
            </v-card-text>
          </v-card>
        </v-col>

        <v-col cols="12" md="4">
          <!-- 商品图片列表 -->
          <v-card v-if="product.images && product.images.length" class="mb-4">
            <v-card-title>商品图片 ({{ product.images.length }})</v-card-title>
            <v-divider />
            <v-card-text>
              <v-row dense>
                <v-col
                  v-for="(image, index) in product.images"
                  :key="index"
                  cols="4"
                >
                  <v-img
                    :src="image"
                    aspect-ratio="1"
                    contain
                    rounded
                    class="cursor-pointer bg-grey-lighten-3"
                    @click="previewImage(image)"
                  />
                </v-col>
              </v-row>
            </v-card-text>
          </v-card>

          <!-- 商户信息 -->
          <v-card class="mb-4">
            <v-card-title>商户信息</v-card-title>
            <v-divider />
            <v-card-text>
              <div class="mb-3">
                <div class="text-caption text-grey">商户名称</div>
                <div class="text-body-2">{{ product.merchant?.name || '-' }}</div>
              </div>
              <div>
                <div class="text-caption text-grey">商户编码</div>
                <div class="text-body-2">{{ product.merchant?.code || '-' }}</div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 扩展信息 -->
          <v-card v-if="hasCustomFields" class="mb-4">
            <v-card-title>扩展信息</v-card-title>
            <v-divider />
            <v-card-text>
              <div
                v-for="field in product.merchant?.custom_fields"
                :key="field.name"
                class="mb-3"
              >
                <div class="text-caption text-grey">{{ field.name }}</div>
                <div class="text-body-2">{{ getCustomFieldDisplayValue(field.name) }}</div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 分销信息 -->
          <v-card v-if="product.distribution_rule" class="mb-4">
            <v-card-title>分销信息</v-card-title>
            <v-divider />
            <v-card-text>
              <div class="mb-3">
                <div class="text-caption text-grey">分销状态</div>
                <v-chip
                  :color="product.distribution_rule.enabled ? 'success' : 'grey'"
                  size="small"
                >
                  {{ product.distribution_rule.enabled ? '已启用' : '未启用' }}
                </v-chip>
              </div>
              <template v-if="product.distribution_rule.enabled">
                <div class="mb-3">
                  <div class="text-caption text-grey">佣金设置</div>
                  <div class="text-body-2 font-weight-medium">
                    <template v-if="product.distribution_rule.commission_type === 'fixed'">
                      固定 ¥{{ Number(product.distribution_rule.commission_value).toFixed(2) }}
                    </template>
                    <template v-else>
                      比例 {{ product.distribution_rule.commission_value }}%
                    </template>
                  </div>
                </div>
                <div v-if="product.distribution_rule.start_at || product.distribution_rule.end_at">
                  <div class="text-caption text-grey">有效期</div>
                  <div class="text-body-2">
                    {{ product.distribution_rule.start_at ? formatDate(product.distribution_rule.start_at) : '不限' }}
                    ~
                    {{ product.distribution_rule.end_at ? formatDate(product.distribution_rule.end_at) : '不限' }}
                  </div>
                </div>
              </template>
            </v-card-text>
          </v-card>

          <!-- 物流规则 -->
          <v-card class="mb-4">
            <v-card-title>物流规则</v-card-title>
            <v-divider />
            <v-card-text>
              <div class="mb-3">
                <div class="text-caption text-grey">物流设置</div>
                <v-chip
                  :color="product.shipping_rule?.enabled ? 'warning' : 'success'"
                  size="small"
                >
                  {{ product.shipping_rule?.enabled ? '自定义规则' : '全国包邮' }}
                </v-chip>
              </div>
              <template v-if="product.shipping_rule?.enabled">
                <!-- 包邮条件 -->
                <div v-if="product.shipping_rule.free_shipping_threshold || product.shipping_rule.default_shipping_fee" class="mb-3">
                  <div class="text-caption text-grey">运费规则</div>
                  <div class="text-body-2 mt-1">
                    <template v-if="product.shipping_rule.free_shipping_threshold && product.shipping_rule.default_shipping_fee">
                      满 {{ product.shipping_rule.free_shipping_threshold }} 元包邮，否则 {{ product.shipping_rule.default_shipping_fee }} 元运费
                    </template>
                    <template v-else-if="product.shipping_rule.default_shipping_fee">
                      固定运费 {{ product.shipping_rule.default_shipping_fee }} 元
                    </template>
                    <template v-else-if="product.shipping_rule.free_shipping_threshold">
                      满 {{ product.shipping_rule.free_shipping_threshold }} 元包邮
                    </template>
                  </div>
                </div>
                <div v-if="product.shipping_rule.restricted_provinces?.length" class="mb-3">
                  <div class="text-caption text-grey">不发货地区</div>
                  <div class="d-flex flex-wrap ga-1 mt-1">
                    <v-chip
                      v-for="province in product.shipping_rule.restricted_provinces"
                      :key="province"
                      size="small"
                      color="error"
                      variant="tonal"
                    >
                      {{ province }}
                    </v-chip>
                  </div>
                </div>
                <div v-if="Object.keys(product.shipping_rule.non_free_shipping || {}).length" class="mb-3">
                  <div class="text-caption text-grey">特定省份运费</div>
                  <div class="d-flex flex-wrap ga-1 mt-1">
                    <v-chip
                      v-for="(fee, province) in product.shipping_rule.non_free_shipping"
                      :key="province"
                      size="small"
                      variant="tonal"
                    >
                      {{ province }} ¥{{ fee }}
                    </v-chip>
                  </div>
                </div>
                <div v-if="product.shipping_rule.remark">
                  <div class="text-caption text-grey">物流备注</div>
                  <div class="text-body-2">{{ product.shipping_rule.remark }}</div>
                </div>
              </template>
            </v-card-text>
          </v-card>

          <!-- 其他信息 -->
          <v-card class="mb-4">
            <v-card-title>其他信息</v-card-title>
            <v-divider />
            <v-card-text>
              <div class="mb-3">
                <div class="text-caption text-grey">状态</div>
                <v-chip
                  :color="statusColor(product.status)"
                  size="small"
                >
                  {{ statusText(product.status) }}
                </v-chip>
              </div>
              <div class="mb-3">
                <div class="text-caption text-grey">标签</div>
                <div>
                  <v-chip
                    v-for="tag in product.tags"
                    :key="tag"
                    size="small"
                    variant="outlined"
                    class="mr-1 mb-1"
                  >
                    {{ tag }}
                  </v-chip>
                  <span v-if="!product.tags || product.tags.length === 0" class="text-body-2 text-grey">无</span>
                </div>
              </div>
              <div class="mb-3">
                <div class="text-caption text-grey">创建时间</div>
                <div class="text-body-2">{{ formatDate(product.created_at) }}</div>
              </div>
              <div>
                <div class="text-caption text-grey">更新时间</div>
                <div class="text-body-2">{{ formatDate(product.updated_at) }}</div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 操作 -->
          <v-card>
            <v-card-title>操作</v-card-title>
            <v-divider />
            <v-card-text>
              <v-btn
                v-if="product.status === 'pending_review'"
                block
                color="success"
                variant="outlined"
                class="mb-2"
                @click="handleApprove"
              >
                <v-icon start>mdi-check-circle</v-icon>
                审核通过
              </v-btn>
              <v-btn
                v-if="product.status === 'pending_review'"
                block
                color="warning"
                variant="outlined"
                class="mb-2"
                @click="handleReject"
              >
                <v-icon start>mdi-close-circle</v-icon>
                审核拒绝
              </v-btn>
              <v-btn
                v-if="product.status !== 'banned'"
                block
                color="error"
                variant="outlined"
                @click="handleBan"
              >
                <v-icon start>mdi-cancel</v-icon>
                封禁商品
              </v-btn>
              <v-btn
                v-else
                block
                color="success"
                variant="outlined"
                @click="handleUnban"
              >
                <v-icon start>mdi-check-circle</v-icon>
                解除封禁
              </v-btn>
            </v-card-text>
          </v-card>
        </v-col>
      </v-row>
    </template>

    <v-skeleton-loader v-else type="card" />

    <!-- 图片预览对话框 -->
    <v-dialog v-model="previewDialog" max-width="800">
      <v-card>
        <v-img :src="previewUrl" max-height="600" contain />
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="previewDialog = false">关闭</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 拒绝审核对话框 -->
    <v-dialog v-model="rejectDialog" max-width="500">
      <v-card>
        <v-card-title>审核拒绝</v-card-title>
        <v-card-text>
          <v-textarea
            v-model="rejectReason"
            label="拒绝原因"
            placeholder="请输入拒绝原因，将会显示给商户"
            rows="4"
            :rules="[(v) => !!v || '请输入拒绝原因']"
            counter
            autocomplete="off"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="rejectDialog = false">取消</v-btn>
          <v-btn color="warning" :disabled="!rejectReason" @click="confirmReject">确认拒绝</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { productApi, type Product } from '@/api/products'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'
import RichTextViewer from '@/components/RichTextViewer.vue'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()
const product = ref<Product | null>(null)
const previewDialog = ref(false)
const previewUrl = ref('')
const rejectDialog = ref(false)
const rejectReason = ref('')

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商品管理', to: { name: 'products' } },
  { title: '商品预览', disabled: true },
])

// 规格相关计算属性
const hasOriginalPrice = computed(() => {
  if (!product.value?.skus) return false
  return product.value.skus.some(sku => sku.original_price && sku.original_price > 0)
})

const hasSkuImages = computed(() => {
  if (!product.value?.skus) return false
  return product.value.skus.some(sku => sku.image)
})

// 检查是否有自定义字段定义
const hasCustomFields = computed(() => {
  return (product.value?.merchant?.custom_fields?.length ?? 0) > 0
})

// 获取自定义字段显示值
const getCustomFieldDisplayValue = (fieldName: string) => {
  const value = product.value?.custom_field_values?.[fieldName]
  if (value === undefined || value === null || value === '') {
    return '-'
  }
  return String(value)
}

const statusText = (status: string) => {
  const map: Record<string, string> = {
    draft: '草稿',
    pending_review: '待审核',
    active: '上架',
    inactive: '下架',
    banned: '已封禁',
  }
  return map[status] || status
}

const statusColor = (status: string) => {
  const map: Record<string, string> = {
    draft: 'grey',
    pending_review: 'info',
    active: 'success',
    inactive: 'warning',
    banned: 'error',
  }
  return map[status] || 'grey'
}

const formatDate = (dateStr: string) => {
  if (!dateStr) return '-'
  return dateStr.slice(0, 10).replace(/-/g, '/') + ' ' + dateStr.slice(11, 16)
}

// 格式化促销时间
const formatPromotionTime = (start?: string | null, end?: string | null) => {
  const formatShort = (dateStr: string) => {
    return dateStr.slice(5, 10).replace(/-/g, '/') + ' ' + dateStr.slice(11, 16)
  }
  
  if (start && end) {
    return `${formatShort(start)} ~ ${formatShort(end)}`
  } else if (start) {
    return `${formatShort(start)} 起`
  } else if (end) {
    return `至 ${formatShort(end)}`
  }
  return '长期有效'
}

const previewImage = (url: string) => {
  previewUrl.value = url.split('?')[0]
  previewDialog.value = true
}

const fetchProduct = async () => {
  try {
    const id = route.params.id as string
    const response = await productApi.get(id)
    product.value = response.data.data.product
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleApprove = async () => {
  if (!product.value) return
  try {
    await productApi.approve(product.value.id)
    toast.success('审核通过，商品已上架')
    fetchProduct()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleReject = () => {
  rejectReason.value = ''
  rejectDialog.value = true
}

const confirmReject = async () => {
  if (!product.value || !rejectReason.value) return
  try {
    await productApi.reject(product.value.id, rejectReason.value)
    toast.success('已拒绝审核')
    rejectDialog.value = false
    fetchProduct()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleBan = async () => {
  if (!product.value) return
  try {
    await productApi.ban(product.value.id)
    toast.success('商品已封禁')
    fetchProduct()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const handleUnban = async () => {
  if (!product.value) return
  try {
    await productApi.unban(product.value.id)
    toast.success('已解除封禁')
    fetchProduct()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

onMounted(() => {
  fetchProduct()
})
</script>

<style scoped>
.cursor-pointer {
  cursor: pointer;
}
</style>
