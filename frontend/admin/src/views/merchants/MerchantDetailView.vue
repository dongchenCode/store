<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <h1>商户详情</h1>
    </div>

    <v-card v-if="merchant" class="pa-6">
      <v-row>
        <v-col cols="12" md="6">
          <div class="mb-4">
            <div class="text-caption text-grey">商户编码</div>
            <div class="text-body-1">{{ merchant.code }}</div>
          </div>
          <div class="mb-4">
            <div class="text-caption text-grey">商户名称</div>
            <div class="text-body-1">{{ merchant.name }}</div>
          </div>
          <div class="mb-4">
            <div class="text-caption text-grey">状态</div>
            <span :class="['status-badge', merchant.status]">
              {{ merchant.status === 'active' ? '正常' : '停用' }}
            </span>
          </div>
        </v-col>
        <v-col cols="12" md="6">
          <div class="mb-4">
            <div class="text-caption text-grey">联系人</div>
            <div class="text-body-1">{{ merchant.contact_name || '-' }}</div>
          </div>
          <div class="mb-4">
            <div class="text-caption text-grey">联系电话</div>
            <div class="text-body-1">{{ merchant.contact_phone || '-' }}</div>
          </div>
          <div class="mb-4">
            <div class="text-caption text-grey">联系邮箱</div>
            <div class="text-body-1">{{ merchant.contact_email || '-' }}</div>
          </div>
        </v-col>
        <v-col cols="12">
          <div class="mb-4">
            <div class="text-caption text-grey">地址</div>
            <div class="text-body-1">{{ merchant.address || '-' }}</div>
          </div>
          <div class="mb-4">
            <div class="text-caption text-grey">描述</div>
            <div class="text-body-1">{{ merchant.description || '-' }}</div>
          </div>
        </v-col>
      </v-row>
    </v-card>

    <v-skeleton-loader v-else type="card" />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { merchantApi, type Merchant } from '@/api/merchants'
import Breadcrumb from '@/components/Breadcrumb.vue'

const route = useRoute()
const merchant = ref<Merchant | null>(null)

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '商户管理', to: { name: 'merchants' } },
  { title: merchant.value?.name || '商户详情', disabled: true },
])

const fetchMerchant = async () => {
  try {
    const id = Number(route.params.id)
    const response = await merchantApi.get(id)
    merchant.value = response.data.data.merchant
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

onMounted(() => {
  fetchMerchant()
})
</script>
