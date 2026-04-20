<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>{{ isEdit ? '编辑会场' : '创建会场' }}</h1>
          <p>{{ isEdit ? '修改会场信息' : '创建新的会场' }}</p>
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
                label="会场名称"
                placeholder="请输入会场名称"
                class="mb-4"
                autocomplete="off"
              />

              <v-text-field
                v-model="form.title"
                :rules="titleRules"
                label="标题"
                placeholder="请输入会场副标题"
                class="mb-4"
                autocomplete="off"
              />

              <v-textarea
                v-model="form.description"
                label="会场描述"
                placeholder="请输入会场描述"
                rows="3"
                auto-grow
                class="mb-4"
              />
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>标签</v-card-title>
            <v-divider />
            <v-card-text>
              <v-combobox
                v-model="form.tags"
                label="会场标签"
                multiple
                chips
                closable-chips
                hint="输入后按回车添加标签"
                persistent-hint
              />
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>会场折扣</v-card-title>
            <v-divider />
            <v-card-text>
              <v-switch
                v-model="form.discount_enabled"
                label="启用折扣"
                color="primary"
                hide-details
                class="mb-4"
              />

              <template v-if="form.discount_enabled">
                <v-select
                  v-model="form.discount_type"
                  :items="discountTypeOptions"
                  item-title="label"
                  item-value="value"
                  label="折扣类型"
                  placeholder="请选择折扣类型"
                  class="mb-4"
                />

                <v-row v-if="form.discount_type === 'amount_off'">
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="form.discount_threshold"
                      label="满足金额"
                      type="number"
                      prefix="满"
                      suffix="元"
                      hint="订单满足此金额可享优惠"
                      persistent-hint
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="form.discount_value"
                      label="减免金额"
                      type="number"
                      prefix="减"
                      suffix="元"
                      hint="优惠减免的金额"
                      persistent-hint
                    />
                  </v-col>
                </v-row>

                <v-row v-else-if="form.discount_type === 'percent_off'">
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="form.discount_threshold"
                      label="满足件数"
                      type="number"
                      prefix="满"
                      suffix="件"
                      hint="购买满足此件数可享优惠"
                      persistent-hint
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model.number="form.discount_value"
                      label="折扣"
                      type="number"
                      suffix="折"
                      hint="如 8.5 表示打 85 折"
                      persistent-hint
                      step="0.1"
                    />
                  </v-col>
                </v-row>

                <v-row class="mt-2">
                  <v-col cols="6">
                    <v-text-field
                      v-model="form.discount_start_at"
                      label="开始时间"
                      type="datetime-local"
                      hint="留空表示立即生效"
                      persistent-hint
                    />
                  </v-col>
                  <v-col cols="6">
                    <v-text-field
                      v-model="form.discount_end_at"
                      label="结束时间"
                      type="datetime-local"
                      hint="留空表示永久有效"
                      persistent-hint
                    />
                  </v-col>
                </v-row>

                <v-alert
                  v-if="discountPreview"
                  type="info"
                  variant="tonal"
                  class="mt-4"
                >
                  <strong>折扣预览：</strong>{{ discountPreview }}
                </v-alert>
              </template>
            </v-card-text>
          </v-card>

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
                <v-select
                  v-model="form.distribution_rule_priority"
                  :items="distributionPriorityOptions"
                  item-title="label"
                  item-value="value"
                  label="规则优先级"
                  hint="当商品和会场都有分销规则时，优先使用哪个规则"
                  persistent-hint
                  class="mb-4"
                />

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
        </v-col>

        <v-col cols="12" lg="4">
          <v-card class="mb-4">
            <v-card-title>会场设置</v-card-title>
            <v-divider />
            <v-card-text>
              <v-select
                v-model="form.section"
                :items="sections"
                item-title="label"
                item-value="value"
                :rules="sectionRules"
                label="所属板块"
                placeholder="请选择板块"
                class="mb-4"
              />

              <v-radio-group v-model="form.status" inline label="状态">
                <v-radio label="未激活" value="inactive" />
                <v-radio label="已激活" value="active" />
              </v-radio-group>

              <v-text-field
                v-model.number="form.sort_order"
                label="排序值"
                type="number"
                hint="数值越大越靠前"
                persistent-hint
                autocomplete="off"
                class="mt-4"
              />
            </v-card-text>
          </v-card>

          <v-card>
            <v-card-title>封面图片</v-card-title>
            <v-divider />
            <v-card-text>
              <ImageUploader
                v-model="coverImages"
                :max-count="5"
                hint="上传会场封面图片，最多5张"
              />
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
          {{ isEdit ? '保存修改' : '创建会场' }}
        </v-btn>
      </div>
    </v-form>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import venuesApi, { type Section, type VenueParams } from '@/api/venues'
import Breadcrumb from '@/components/Breadcrumb.vue'
import ImageUploader from '@/components/ImageUploader.vue'
import { useToastStore } from '@/stores/toast'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()

const isEdit = computed(() => !!route.params.id)
const venueId = computed(() => route.params.id as string)

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '会场管理', to: { name: 'venues' } },
  { title: isEdit.value ? '编辑会场' : '创建会场', disabled: true },
])

const formRef = ref()
const saving = ref(false)
const loading = ref(false)
const sections = ref<Section[]>([])

// 折扣类型选项
const discountTypeOptions = [
  { value: 'amount_off', label: '满减（满多少金额减多少）' },
  { value: 'percent_off', label: '满件折（满多少件打几折）' },
]

// 分销佣金类型选项
const commissionTypeOptions = [
  { value: 'fixed', label: '固定金额' },
  { value: 'percent', label: '百分比' },
]

// 分销规则优先级选项
const distributionPriorityOptions = [
  { value: 'product', label: '商品规则优先' },
  { value: 'venue', label: '会场规则优先' },
]

// 分销规则
const distributionRule = ref({
  enabled: false,
  commission_type: 'percent' as 'fixed' | 'percent',
  commission_value: 10,
  start_at: null as string | null,
  end_at: null as string | null,
})

// 用于 ImageUploader 的数组
const coverImages = ref<string[]>([])

// 监听 coverImages 变化，更新 form.cover_images
watch(coverImages, (newVal) => {
  form.value.cover_images = newVal
})

const form = ref<VenueParams>({
  name: '',
  title: '',
  description: '',
  tags: [],
  section: '',
  status: 'inactive',
  sort_order: 0,
  cover_images: [],
  // 折扣相关
  discount_enabled: false,
  discount_type: null,
  discount_threshold: null,
  discount_value: null,
  discount_start_at: null,
  discount_end_at: null,
  // 分销规则
  distribution_rule_priority: 'product',
})

// 折扣预览
const discountPreview = computed(() => {
  if (!form.value.discount_enabled || !form.value.discount_type) return null
  if (!form.value.discount_threshold || !form.value.discount_value) return null

  if (form.value.discount_type === 'amount_off') {
    return `满 ${form.value.discount_threshold} 元减 ${form.value.discount_value} 元`
  } else if (form.value.discount_type === 'percent_off') {
    return `满 ${form.value.discount_threshold} 件打 ${form.value.discount_value} 折`
  }
  return null
})

// 表单验证规则
const nameRules = [
  (v: string) => !!v || '请输入会场名称',
]

const titleRules: ((v: string) => boolean | string)[] = []

const sectionRules = [
  (v: string) => !!v || '请选择所属板块',
]

// 加载板块选项
const loadSections = async () => {
  try {
    const response = await venuesApi.getSections()
    if (response.data.success) {
      sections.value = response.data.data.sections
    }
  } catch (error) {
    console.error('加载板块选项失败:', error)
    toast.error('加载板块选项失败')
  }
}

// 加载会场详情（编辑模式）
const loadVenue = async () => {
  if (!isEdit.value) return

  loading.value = true
  try {
    const response = await venuesApi.get(venueId.value)
    if (response.data.success) {
      const venue = response.data.data.venue
      form.value = {
        name: venue.name,
        title: venue.title,
        description: venue.description || '',
        tags: venue.tags || [],
        section: venue.section,
        status: venue.status,
        sort_order: venue.sort_order,
        cover_images: venue.cover_images || [],
        // 折扣相关
        discount_enabled: venue.discount_enabled || false,
        discount_type: venue.discount_type || null,
        discount_threshold: venue.discount_threshold || null,
        discount_value: venue.discount_value || null,
        discount_start_at: venue.discount_start_at ? formatDateTimeLocal(venue.discount_start_at) : null,
        discount_end_at: venue.discount_end_at ? formatDateTimeLocal(venue.discount_end_at) : null,
        // 分销规则
        distribution_rule_priority: venue.distribution_rule_priority || 'product',
      }
      // 设置封面图片
      coverImages.value = venue.cover_images || []
      // 设置分销规则
      if (venue.distribution_rule) {
        distributionRule.value = {
          enabled: venue.distribution_rule.enabled,
          commission_type: venue.distribution_rule.commission_type,
          commission_value: venue.distribution_rule.commission_value,
          start_at: venue.distribution_rule.start_at ? formatDateTimeLocal(venue.distribution_rule.start_at) : null,
          end_at: venue.distribution_rule.end_at ? formatDateTimeLocal(venue.distribution_rule.end_at) : null,
        }
      }
    }
  } catch (error) {
    console.error('加载会场详情失败:', error)
    toast.error('加载会场详情失败')
  } finally {
    loading.value = false
  }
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

// 提交表单
const handleSubmit = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid) return

  saving.value = true
  try {
    // 构建提交数据
    const submitData = {
      ...form.value,
      distribution_rule: distributionRule.value.enabled ? {
        enabled: distributionRule.value.enabled,
        commission_type: distributionRule.value.commission_type,
        commission_value: distributionRule.value.commission_value,
        start_at: distributionRule.value.start_at || null,
        end_at: distributionRule.value.end_at || null,
      } : null
    }
    
    if (isEdit.value) {
      await venuesApi.update(venueId.value, submitData)
      toast.success('会场更新成功')
    } else {
      await venuesApi.create(submitData)
      toast.success('会场创建成功')
    }
    router.push({ name: 'venues' })
  } catch (error: any) {
    console.error('保存失败:', error)
    const message = error.response?.data?.message || '保存失败，请重试'
    toast.error(message)
  } finally {
    saving.value = false
  }
}

// 返回
const goBack = () => {
  router.push({ name: 'venues' })
}

onMounted(() => {
  loadSections()
  loadVenue()
})
</script>

<style scoped>
.page-container {
  max-width: 1400px;
  margin: 0 auto;
  padding: 24px;
}

.page-header {
  margin-bottom: 24px;
}

.page-header h1 {
  margin: 0 0 4px 0;
  font-size: 24px;
  font-weight: 500;
}

.page-header p {
  margin: 0;
  color: rgba(0, 0, 0, 0.6);
}

.gap-3 {
  gap: 12px;
}
</style>
