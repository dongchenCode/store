<template>
  <div class="commissions-view">
    <!-- 标签页 -->
    <van-tabs v-model:active="activeTab" sticky @change="onTabChange">
      <van-tab title="全部" name="all" />
      <van-tab title="待结算" name="pending" />
      <van-tab title="已结算" name="settled" />
      <van-tab title="已取消" name="cancelled" />
    </van-tabs>

    <!-- 列表 -->
    <van-pull-refresh v-model="refreshing" @refresh="onRefresh">
      <van-list
        v-model:loading="loading"
        :finished="finished"
        :finished-text="records.length > 0 ? '没有更多了' : ''"
        @load="loadMore"
      >
        <div v-for="record in records" :key="record.id" class="commission-item">
          <div class="item-header">
            <span class="order-no">订单 {{ record.order_no }}</span>
            <van-tag :type="getStatusType(record.status)" size="medium">
              {{ record.status_text }}
            </van-tag>
          </div>
          <div class="item-body">
            <div class="info-row">
              <span class="label">佣金层级</span>
              <span class="value">{{ record.level }}级分销</span>
            </div>
            <div class="info-row">
              <span class="label">商品金额</span>
              <span class="value">¥{{ record.item_amount.toFixed(2) }}</span>
            </div>
            <div class="info-row">
              <span class="label">佣金金额</span>
              <span class="value commission">+¥{{ record.commission_amount.toFixed(2) }}</span>
            </div>
          </div>
          <div class="item-footer">
            <span class="time">{{ formatDate(record.created_at) }}</span>
            <span v-if="record.settled_at" class="settled-time">
              结算时间: {{ formatDate(record.settled_at) }}
            </span>
          </div>
        </div>

        <van-empty v-if="!loading && records.length === 0" description="暂无佣金记录" />
      </van-list>
    </van-pull-refresh>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import distributorApi, { type CommissionRecord } from '@/api/distributor'

const router = useRouter()

// 状态
const activeTab = ref('all')
const loading = ref(false)
const refreshing = ref(false)
const finished = ref(false)
const records = ref<CommissionRecord[]>([])
const page = ref(1)
const perPage = 20

// 格式化日期
const formatDate = (dateStr: string) => {
  if (!dateStr) return '-'
  return dateStr.slice(0, 10).replace(/-/g, '/') + ' ' + dateStr.slice(11, 16)
}

// 状态类型
const getStatusType = (status: string) => {
  const types: Record<string, 'warning' | 'success' | 'default'> = {
    pending: 'warning',
    settled: 'success',
    cancelled: 'default'
  }
  return types[status] || 'default'
}

// 加载数据
const loadData = async (isRefresh = false) => {
  if (isRefresh) {
    page.value = 1
    finished.value = false
  }

  loading.value = true
  try {
    const status = activeTab.value === 'all' ? undefined : activeTab.value
    const res = await distributorApi.getCommissions({
      page: page.value,
      per_page: perPage,
      status
    })

    if (res.data.success) {
      const list = res.data.data.list
      if (isRefresh) {
        records.value = list
      } else {
        records.value.push(...list)
      }

      if (list.length < perPage) {
        finished.value = true
      }
      page.value++
    }
  } catch (error) {
    console.error('Failed to load commissions', error)
    finished.value = true
  } finally {
    loading.value = false
    refreshing.value = false
  }
}

// 加载更多
const loadMore = () => {
  loadData()
}

// 刷新
const onRefresh = () => {
  loadData(true)
}

// 切换标签
const onTabChange = () => {
  records.value = []
  loadData(true)
}

onMounted(() => {
  loadData(true)
})
</script>

<style scoped>
.commissions-view {
  min-height: 100vh;
  background: #f5f5f5;
}

.commission-item {
  background: white;
  margin: 12px;
  border-radius: 8px;
  padding: 12px;
}

.item-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
}

.order-no {
  font-weight: bold;
  font-size: 14px;
}

.item-body {
  border-top: 1px solid #f5f5f5;
  border-bottom: 1px solid #f5f5f5;
  padding: 12px 0;
}

.info-row {
  display: flex;
  justify-content: space-between;
  margin-bottom: 8px;
}

.info-row:last-child {
  margin-bottom: 0;
}

.info-row .label {
  color: #999;
  font-size: 13px;
}

.info-row .value {
  font-size: 13px;
}

.info-row .commission {
  color: #ee0a24;
  font-weight: bold;
}

.item-footer {
  display: flex;
  justify-content: space-between;
  padding-top: 12px;
  font-size: 12px;
  color: #999;
}
</style>
