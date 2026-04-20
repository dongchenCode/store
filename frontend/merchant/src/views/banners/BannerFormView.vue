<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>{{ isEdit ? '编辑轮播图' : '新增轮播图' }}</h1>
          <p>{{ isEdit ? '修改轮播图信息' : '配置小程序首页轮播图' }}</p>
        </div>
      </div>
    </div>

    <v-form ref="formRef" v-model="valid" autocomplete="off" @submit.prevent="handleSubmit">
      <v-row>
        <v-col cols="12" lg="8">
          <v-card class="mb-4" :loading="loading">
            <v-card-title>基本信息</v-card-title>
            <v-divider />
            <v-card-text>
              <v-text-field
                v-model="form.title"
                label="标题"
                placeholder="请输入轮播图标题"
                :rules="[rules.required]"
                class="mb-4"
                autocomplete="off"
              />

              <div class="mb-2">轮播图 <span class="text-error">*</span></div>
              <ImageUploader
                v-model="imageUrlArray"
                :max-count="1"
                :aspect-ratio="2.5"
                hint="建议尺寸 750x300，支持 JPG/PNG 格式"
              />
              <div v-if="!form.image_url && submitted" class="text-error text-caption mt-1">
                请上传轮播图
              </div>

              <v-text-field
                v-model="form.link_url"
                label="跳转链接"
                placeholder="输入小程序页面路径或 http(s) 链接"
                class="mt-6"
                autocomplete="off"
                hint="示例: /pages/goods/details/index?spuId=xxx 或 https://example.com"
                persistent-hint
              />
            </v-card-text>
          </v-card>
        </v-col>

        <v-col cols="12" lg="4">
          <v-card class="mb-4">
            <v-card-title>展示设置</v-card-title>
            <v-divider />
            <v-card-text>
              <v-select
                v-model="form.platform"
                :items="platformOptions"
                label="展示平台"
                :rules="[rules.required]"
                class="mb-4"
              />

              <v-select
                v-model="form.status"
                :items="statusOptions"
                label="状态"
                :rules="[rules.required]"
                class="mb-4"
              />

              <v-text-field
                v-model.number="form.sort_order"
                label="排序"
                type="number"
                :rules="[rules.required]"
                hint="数值越小越靠前"
                persistent-hint
                class="mb-4"
              />
            </v-card-text>
          </v-card>

          <v-card>
            <v-card-title>有效期</v-card-title>
            <v-divider />
            <v-card-text>
              <v-text-field
                v-model="form.start_at"
                label="开始时间"
                type="datetime-local"
                clearable
                class="mb-4"
              />
              <v-text-field
                v-model="form.end_at"
                label="结束时间"
                type="datetime-local"
                clearable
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
          :loading="submitting"
          :disabled="!valid || !form.image_url"
        >
          {{ isEdit ? '保存修改' : '创建轮播图' }}
        </v-btn>
      </div>
    </v-form>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'
import ImageUploader from '@/components/ImageUploader.vue'
import { getBanner, createBanner, updateBanner, type BannerFormData } from '@/api/banners'
import dayjs from 'dayjs'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()

const isEdit = computed(() => !!route.params.id)
const bannerId = computed(() => Number(route.params.id))

const goBack = () => {
  router.push({ name: 'banners' })
}

const breadcrumbs = computed(() => [
  { title: '首页', to: { name: 'dashboard' } },
  { title: '轮播图管理', to: { name: 'banners' } },
  { title: isEdit.value ? '编辑轮播图' : '新增轮播图', disabled: true },
])

const platformOptions = [
  { title: '全部平台', value: 'all' },
  { title: '小程序', value: 'miniprogram' },
  { title: 'H5', value: 'h5' },
  { title: 'APP', value: 'app' },
]

const statusOptions = [
  { title: '启用', value: 'active' },
  { title: '禁用', value: 'inactive' },
]

const rules = {
  required: (v: any) => !!v || v === 0 || '此项必填',
}

const formRef = ref()
const valid = ref(false)
const loading = ref(false)
const submitting = ref(false)
const submitted = ref(false)

const form = ref<BannerFormData>({
  title: '',
  image_url: '',
  link_url: '',
  platform: 'miniprogram',
  status: 'active',
  sort_order: 0,
  start_at: null,
  end_at: null,
})

// 将单图字符串转换为数组，以适配 ImageUploader 组件
const imageUrlArray = computed({
  get: () => form.value.image_url ? [form.value.image_url] : [],
  set: (val: string[]) => {
    form.value.image_url = val.length > 0 ? val[0] : ''
  }
})

const fetchBanner = async () => {
  if (!isEdit.value) return
  loading.value = true
  try {
    const { data } = await getBanner(bannerId.value)
    if (data.success) {
      const banner = data.data.banner
      form.value = {
        title: banner.title,
        image_url: banner.image_url,
        link_url: banner.link_url || '',
        platform: banner.platform,
        status: banner.status,
        sort_order: banner.sort_order,
        start_at: banner.start_at ? dayjs(banner.start_at).format('YYYY-MM-DDTHH:mm') : null,
        end_at: banner.end_at ? dayjs(banner.end_at).format('YYYY-MM-DDTHH:mm') : null,
      }
    }
  } catch (e: any) {
    toast.error(e.response?.data?.message || '加载失败')
    router.push({ name: 'banners' })
  } finally {
    loading.value = false
  }
}

const handleSubmit = async () => {
  submitted.value = true
  if (!form.value.image_url) return

  const { valid: isValid } = await formRef.value.validate()
  if (!isValid) return

  submitting.value = true
  try {
    const payload = {
      ...form.value,
      start_at: form.value.start_at || null,
      end_at: form.value.end_at || null,
    }

    if (isEdit.value) {
      const { data } = await updateBanner(bannerId.value, payload)
      if (data.success) {
        toast.success('保存成功')
        router.push({ name: 'banners' })
      }
    } else {
      const { data } = await createBanner(payload)
      if (data.success) {
        toast.success('创建成功')
        router.push({ name: 'banners' })
      }
    }
  } catch (e: any) {
    toast.error(e.response?.data?.message || '操作失败')
  } finally {
    submitting.value = false
  }
}

onMounted(() => {
  fetchBanner()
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
