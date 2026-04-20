<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>分销规则</h1>
          <p>设置商品和会场的分销佣金规则</p>
        </div>
        <div class="d-flex ga-2">
          <v-btn color="grey" variant="outlined" @click="showSettingsDialog = true">
            <v-icon start>mdi-cog</v-icon>
            分销设置
          </v-btn>
          <v-btn color="primary" @click="openCreateDialog">
            <v-icon start>mdi-plus</v-icon>
            添加规则
          </v-btn>
        </div>
      </div>
    </div>

    <div class="search-bar">
      <v-select
        v-model="filterType"
        :items="typeOptions"
        placeholder="规则类型"
        hide-details
        clearable
        variant="outlined"
        rounded="lg"
        style="max-width: 160px"
      />
      <v-btn icon="mdi-refresh" variant="tonal" @click="loadRules">
        <v-icon>mdi-refresh</v-icon>
        <v-tooltip activator="parent" location="top">刷新</v-tooltip>
      </v-btn>
    </div>

    <!-- 规则列表 -->
    <v-card>
      <v-data-table
        :headers="headers"
        :items="rules"
        :loading="loading"
        :items-per-page="pagination.per_page"
        hide-default-footer
      >
        <template #item.target="{ item }">
          <v-chip :color="item.target_type === 'Product' ? 'primary' : 'success'" size="small">
            {{ item.target_type === 'Product' ? '商品' : '会场' }}
          </v-chip>
          <span class="ml-2">{{ item.target_id }}</span>
        </template>

        <template #item.level1_commission="{ item }">
          <span class="font-weight-medium">
            {{ item.level1_commission_type === 'fixed' ? '¥' : '' }}{{ item.level1_commission_value }}{{ item.level1_commission_type === 'percent' ? '%' : '' }}
          </span>
        </template>

        <template #item.level2_commission="{ item }">
          <span class="font-weight-medium">
            {{ item.level2_commission_type === 'fixed' ? '¥' : '' }}{{ item.level2_commission_value }}{{ item.level2_commission_type === 'percent' ? '%' : '' }}
          </span>
        </template>

        <template #item.period="{ item }">
          <template v-if="item.start_at || item.end_at">
            <div class="text-caption">
              {{ item.start_at ? formatDate(item.start_at) : '不限' }}
              ~
              {{ item.end_at ? formatDate(item.end_at) : '不限' }}
            </div>
          </template>
          <span v-else class="text-grey">永久有效</span>
        </template>

        <template #item.status="{ item }">
          <v-chip :color="item.enabled && item.in_period ? 'success' : 'grey'" size="small">
            {{ item.enabled && item.in_period ? '生效中' : item.enabled ? '未到时间' : '已禁用' }}
          </v-chip>
        </template>

        <template #item.actions="{ item }">
          <v-btn icon size="small" variant="text" @click="toggleRule(item)">
            <v-icon>{{ item.enabled ? 'mdi-pause' : 'mdi-play' }}</v-icon>
            <v-tooltip activator="parent">{{ item.enabled ? '禁用' : '启用' }}</v-tooltip>
          </v-btn>
          <v-btn icon size="small" variant="text" @click="openEditDialog(item)">
            <v-icon>mdi-pencil</v-icon>
            <v-tooltip activator="parent">编辑</v-tooltip>
          </v-btn>
          <v-btn icon size="small" variant="text" color="error" @click="confirmDelete(item)">
            <v-icon>mdi-delete</v-icon>
            <v-tooltip activator="parent">删除</v-tooltip>
          </v-btn>
        </template>
      </v-data-table>

      <div class="d-flex justify-center pa-4">
        <v-pagination
          v-model="pagination.current_page"
          :length="pagination.total_pages"
          :total-visible="7"
          @update:model-value="loadRules"
        />
      </div>
    </v-card>

    <!-- 创建/编辑规则对话框 -->
    <v-dialog v-model="showRuleDialog" max-width="600" persistent>
      <v-card>
        <v-card-title>{{ isEditing ? '编辑分销规则' : '添加分销规则' }}</v-card-title>
        <v-card-text>
          <v-form>
            <v-row>
              <v-col cols="12" md="6">
                <v-select
                  v-model="ruleForm.target_type"
                  :items="typeOptions"
                  label="规则类型"
                  variant="outlined"
                  :disabled="isEditing"
                  :rules="[v => !!v || '请选择规则类型']"
                />
              </v-col>
              <v-col cols="12" md="6">
                <v-text-field
                  v-model="ruleForm.target_id"
                  label="目标ID"
                  variant="outlined"
                  :disabled="isEditing"
                  :rules="[v => !!v || '请输入目标ID']"
                  hint="商品ID 或 会场ID"
                  persistent-hint
                />
              </v-col>
            </v-row>

            <v-divider class="my-4" />
            <div class="text-subtitle-2 mb-3">一级分销商佣金</div>
            <v-row>
              <v-col cols="12" md="6">
                <v-select
                  v-model="ruleForm.level1_commission_type"
                  :items="commissionTypeOptions"
                  label="佣金类型"
                  variant="outlined"
                  :rules="[v => !!v || '请选择佣金类型']"
                />
              </v-col>
              <v-col cols="12" md="6">
                <v-text-field
                  v-model.number="ruleForm.level1_commission_value"
                  :label="ruleForm.level1_commission_type === 'fixed' ? '佣金金额 (元)' : '佣金比例 (%)'"
                  variant="outlined"
                  type="number"
                  min="0"
                  :max="ruleForm.level1_commission_type === 'percent' ? 100 : undefined"
                  :rules="[v => v >= 0 || '佣金不能为负数']"
                />
              </v-col>
            </v-row>

            <v-divider class="my-4" />
            <div class="text-subtitle-2 mb-3">二级分销商佣金</div>
            <v-row>
              <v-col cols="12" md="6">
                <v-select
                  v-model="ruleForm.level2_commission_type"
                  :items="commissionTypeOptions"
                  label="佣金类型"
                  variant="outlined"
                  :rules="[v => !!v || '请选择佣金类型']"
                />
              </v-col>
              <v-col cols="12" md="6">
                <v-text-field
                  v-model.number="ruleForm.level2_commission_value"
                  :label="ruleForm.level2_commission_type === 'fixed' ? '佣金金额 (元)' : '佣金比例 (%)'"
                  variant="outlined"
                  type="number"
                  min="0"
                  :max="ruleForm.level2_commission_type === 'percent' ? 100 : undefined"
                  :rules="[v => v >= 0 || '佣金不能为负数']"
                />
              </v-col>
            </v-row>

            <v-divider class="my-4" />
            <div class="text-subtitle-2 mb-3">有效期（可选）</div>
            <v-row>
              <v-col cols="12" md="6">
                <v-text-field
                  v-model="ruleForm.start_at"
                  label="开始时间"
                  variant="outlined"
                  type="datetime-local"
                  clearable
                />
              </v-col>
              <v-col cols="12" md="6">
                <v-text-field
                  v-model="ruleForm.end_at"
                  label="结束时间"
                  variant="outlined"
                  type="datetime-local"
                  clearable
                />
              </v-col>
            </v-row>

            <v-switch
              v-model="ruleForm.enabled"
              label="立即启用"
              color="primary"
            />
          </v-form>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showRuleDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="saving" @click="saveRule">保存</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 分销设置对话框 -->
    <v-dialog v-model="showSettingsDialog" max-width="500">
      <v-card>
        <v-card-title>分销设置</v-card-title>
        <v-card-text>
          <v-select
            v-model="settings.rule_priority"
            :items="priorityOptions"
            label="规则优先级"
            variant="outlined"
            hint="当商品和会场都有分销规则时，优先使用哪个规则"
            persistent-hint
            class="mb-4"
          />
          <v-text-field
            v-model.number="settings.min_withdrawal_amount"
            label="最低提现金额"
            variant="outlined"
            type="number"
            prefix="¥"
            min="0"
            class="mb-4"
          />
          <v-switch
            v-model="settings.distributor_approval_required"
            label="分销商申请需要审核"
            color="primary"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showSettingsDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="savingSettings" @click="saveSettings">保存</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 删除确认对话框 -->
    <v-dialog v-model="showDeleteDialog" max-width="400">
      <v-card>
        <v-card-title>删除确认</v-card-title>
        <v-card-text>确定要删除这条分销规则吗？删除后不可恢复。</v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showDeleteDialog = false">取消</v-btn>
          <v-btn color="error" :loading="deleting" @click="deleteRule">删除</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted, watch } from 'vue'
import { distributionRulesApi, type DistributionRule, type DistributionSettings } from '@/api/distribution'
import Breadcrumb from '@/components/Breadcrumb.vue'
import { useToastStore } from '@/stores/toast'

const toast = useToastStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '分销规则' }
]

// 状态
const loading = ref(false)
const rules = ref<DistributionRule[]>([])
const pagination = reactive({
  current_page: 1,
  total_pages: 1,
  total_count: 0,
  per_page: 20
})

// 筛选
const filterType = ref<'Product' | 'Venue' | null>(null)

// 选项
const typeOptions = [
  { title: '商品', value: 'Product' },
  { title: '会场', value: 'Venue' }
]

const commissionTypeOptions = [
  { title: '固定金额', value: 'fixed' },
  { title: '百分比', value: 'percent' }
]

const priorityOptions = [
  { title: '商品规则优先', value: 'product' },
  { title: '会场规则优先', value: 'venue' }
]

// 表格头
const headers = [
  { title: '规则目标', key: 'target', sortable: false },
  { title: '一级佣金', key: 'level1_commission', sortable: false },
  { title: '二级佣金', key: 'level2_commission', sortable: false },
  { title: '有效期', key: 'period', sortable: false },
  { title: '状态', key: 'status', sortable: false },
  { title: '操作', key: 'actions', sortable: false, width: 150 }
]

// 对话框
const showRuleDialog = ref(false)
const showSettingsDialog = ref(false)
const showDeleteDialog = ref(false)
const isEditing = ref(false)
const saving = ref(false)
const savingSettings = ref(false)
const deleting = ref(false)
const ruleToDelete = ref<DistributionRule | null>(null)

// 表单
const ruleForm = ref<{
  target_type: 'Product' | 'Venue'
  target_id: string
  level1_commission_type: 'fixed' | 'percent'
  level1_commission_value: number
  level2_commission_type: 'fixed' | 'percent'
  level2_commission_value: number
  start_at: string | null
  end_at: string | null
  enabled: boolean
  id?: number
}>({
  target_type: 'Product',
  target_id: '',
  level1_commission_type: 'percent',
  level1_commission_value: 10,
  level2_commission_type: 'percent',
  level2_commission_value: 5,
  start_at: null,
  end_at: null,
  enabled: true,
  id: undefined
})

// 设置
const settings = reactive<DistributionSettings>({
  rule_priority: 'product',
  min_withdrawal_amount: 100,
  distributor_approval_required: false
})

// 格式化日期
const formatDate = (dateStr: string) => {
  const date = new Date(dateStr)
  return date.toLocaleString('zh-CN', { 
    year: 'numeric', 
    month: '2-digit', 
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit'
  })
}

// 加载规则列表
const loadRules = async () => {
  loading.value = true
  try {
    const params: any = {
      page: pagination.current_page,
      per_page: pagination.per_page
    }
    if (filterType.value) {
      params.target_type = filterType.value
    }
    const res = await distributionRulesApi.list(params)
    if (res.data.success) {
      rules.value = res.data.data.list
      Object.assign(pagination, res.data.meta.pagination)
    }
  } catch (error: any) {
    toast.error(error.message || '加载失败')
  } finally {
    loading.value = false
  }
}

// 加载设置
const loadSettings = async () => {
  try {
    const res = await distributionRulesApi.getSettings()
    if (res.data.success) {
      Object.assign(settings, res.data.data)
    }
  } catch (error) {
    console.error('Failed to load settings', error)
  }
}

// 打开创建对话框
const openCreateDialog = () => {
  isEditing.value = false
  ruleForm.value = {
    target_type: 'Product',
    target_id: '',
    level1_commission_type: 'percent',
    level1_commission_value: 10,
    level2_commission_type: 'percent',
    level2_commission_value: 5,
    start_at: null,
    end_at: null,
    enabled: true
  }
  showRuleDialog.value = true
}

// 打开编辑对话框
const openEditDialog = (rule: DistributionRule) => {
  isEditing.value = true
  ruleForm.value = {
    id: rule.id,
    target_type: rule.target_type,
    target_id: rule.target_id,
    level1_commission_type: rule.level1_commission_type,
    level1_commission_value: rule.level1_commission_value,
    level2_commission_type: rule.level2_commission_type,
    level2_commission_value: rule.level2_commission_value,
    start_at: rule.start_at ? rule.start_at.slice(0, 16) : null,
    end_at: rule.end_at ? rule.end_at.slice(0, 16) : null,
    enabled: rule.enabled
  }
  showRuleDialog.value = true
}

// 保存规则
const saveRule = async () => {
  saving.value = true
  try {
    const data = {
      target_type: ruleForm.value.target_type,
      target_id: ruleForm.value.target_id,
      level1_commission_type: ruleForm.value.level1_commission_type,
      level1_commission_value: ruleForm.value.level1_commission_value,
      level2_commission_type: ruleForm.value.level2_commission_type,
      level2_commission_value: ruleForm.value.level2_commission_value,
      start_at: ruleForm.value.start_at || null,
      end_at: ruleForm.value.end_at || null,
      enabled: ruleForm.value.enabled
    }

    if (isEditing.value) {
      await distributionRulesApi.update(ruleForm.value.id, data)
      toast.success('规则已更新')
    } else {
      await distributionRulesApi.create(data)
      toast.success('规则已创建')
    }
    showRuleDialog.value = false
    loadRules()
  } catch (error: any) {
    toast.error(error.response?.data?.message || '保存失败')
  } finally {
    saving.value = false
  }
}

// 切换规则状态
const toggleRule = async (rule: DistributionRule) => {
  try {
    await distributionRulesApi.toggle(rule.id)
    toast.success(rule.enabled ? '规则已禁用' : '规则已启用')
    loadRules()
  } catch (error: any) {
    toast.error(error.response?.data?.message || '操作失败')
  }
}

// 确认删除
const confirmDelete = (rule: DistributionRule) => {
  ruleToDelete.value = rule
  showDeleteDialog.value = true
}

// 删除规则
const deleteRule = async () => {
  if (!ruleToDelete.value) return
  deleting.value = true
  try {
    await distributionRulesApi.delete(ruleToDelete.value.id)
    toast.success('规则已删除')
    showDeleteDialog.value = false
    loadRules()
  } catch (error: any) {
    toast.error(error.response?.data?.message || '删除失败')
  } finally {
    deleting.value = false
  }
}

// 保存设置
const saveSettings = async () => {
  savingSettings.value = true
  try {
    await distributionRulesApi.updateSettings(settings)
    toast.success('设置已保存')
    showSettingsDialog.value = false
  } catch (error: any) {
    toast.error(error.response?.data?.message || '保存失败')
  } finally {
    savingSettings.value = false
  }
}

// 监听筛选变化
watch(filterType, () => {
  pagination.current_page = 1
  loadRules()
})

onMounted(() => {
  loadRules()
  loadSettings()
})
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

.search-bar {
  display: flex;
  gap: 12px;
  align-items: center;
  margin-bottom: 16px;
  flex-wrap: wrap;
}
</style>
