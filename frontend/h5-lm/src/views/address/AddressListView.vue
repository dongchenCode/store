<template>
  <div class="address-list-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 加载状态 -->
      <div v-if="loading" class="loading-section">
        <van-loading type="spinner" />
      </div>

      <!-- 空状态 -->
      <van-empty v-else-if="addresses.length === 0" image="search" description="暂无收货地址">
        <van-button round type="primary" @click="onAdd">添加地址</van-button>
      </van-empty>

      <!-- 地址列表 -->
      <div v-else class="address-list">
        <div 
          v-for="addr in addresses" 
          :key="addr.id" 
          class="address-card"
          :class="{ 'is-default': addr.isDefault }"
        >
          <!-- 默认标签 -->
          <div v-if="addr.isDefault" class="default-badge">默认</div>
          
          <!-- 地址信息 -->
          <div class="address-info" @click="onEdit(addr)">
            <div class="address-header">
              <span class="name">{{ addr.name }}</span>
              <span class="phone">{{ addr.tel }}</span>
            </div>
            <div class="address-detail">{{ addr.address }}</div>
          </div>
          
          <!-- 操作按钮 -->
          <div class="address-actions">
            <span 
              v-if="!addr.isDefault"
              class="action-link primary"
              @click="onSetDefault(addr)"
            >
              <van-icon name="star-o" />
              设为默认
            </span>
            <span class="action-link" @click="onEdit(addr)">
              <van-icon name="edit" />
              编辑
            </span>
            <span class="action-link danger" @click="onDelete(addr)">
              <van-icon name="delete-o" />
              删除
            </span>
          </div>
        </div>

        <!-- 新增地址按钮 -->
        <div class="add-section">
          <van-button round block type="primary" icon="plus" @click="onAdd">
            新增收货地址
          </van-button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, onActivated } from 'vue'
import { useRouter } from 'vue-router'
import { showSuccessToast, showConfirmDialog } from 'vant'
import addressApi from '@/api/address'

const router = useRouter()

const loading = ref(true)
const addresses = ref<any[]>([])

// 加载地址列表
const loadAddresses = async () => {
  loading.value = true
  try {
    const response = await addressApi.list()
    if (response.data.success) {
      addresses.value = (response.data.data.addresses || []).map((addr: any) => ({
        id: addr.id,
        name: addr.name,
        tel: addr.phone,
        address: `${addr.province}${addr.city}${addr.district}${addr.detail}`,
        isDefault: addr.is_default,
      }))
    }
  } catch (error) {
    console.error('加载地址失败:', error)
  } finally {
    loading.value = false
  }
}

// 添加地址
const onAdd = () => {
  router.push({ name: 'address-edit' })
}

// 编辑地址
const onEdit = (item: any) => {
  router.push({ name: 'address-edit', params: { id: item.id } })
}

// 设为默认地址
const onSetDefault = async (item: any) => {
  try {
    const response = await addressApi.update(item.id, {
      address: { is_default: true }
    })
    if (response.data.success) {
      showSuccessToast('已设为默认地址')
      loadAddresses()
    }
  } catch (error) {
    console.error('设置默认地址失败:', error)
  }
}

// 删除地址
const onDelete = async (item: any) => {
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: '确定要删除这个地址吗？',
    })
    
    const response = await addressApi.delete(item.id)
    if (response.data.success) {
      showSuccessToast('删除成功')
      loadAddresses()
    }
  } catch (error) {
    // 用户取消不处理
  }
}

onMounted(() => {
  loadAddresses()
})

// 页面被激活时刷新
onActivated(() => {
  loadAddresses()
})
</script>

<style scoped lang="scss">
.address-list-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: #f7f8fa;
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
  padding: 12px;
}

.loading-section {
  display: flex;
  justify-content: center;
  padding: 48px;
}

.address-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.address-card {
  background: #fff;
  border-radius: 12px;
  padding: 16px;
  position: relative;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.04);
  
  &.is-default {
    border: 2px solid var(--van-primary-color);
    background: linear-gradient(135deg, rgba(25, 137, 250, 0.03) 0%, #fff 100%);
  }
}

.default-badge {
  position: absolute;
  top: 0;
  right: 0;
  background: var(--van-primary-color);
  color: #fff;
  font-size: 10px;
  padding: 2px 8px;
  border-radius: 0 10px 0 8px;
}

.address-info {
  padding-bottom: 12px;
  border-bottom: 1px solid #f5f5f5;
  margin-bottom: 12px;
}

.address-header {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 8px;
  
  .name {
    font-size: 16px;
    font-weight: 600;
    color: #323233;
  }
  
  .phone {
    font-size: 14px;
    color: #646566;
  }
}

.address-detail {
  font-size: 14px;
  color: #646566;
  line-height: 1.5;
}

.address-actions {
  display: flex;
  justify-content: flex-end;
  gap: 16px;
}

.action-link {
  display: flex;
  align-items: center;
  gap: 4px;
  font-size: 13px;
  color: #646566;
  cursor: pointer;
  
  &:active {
    opacity: 0.7;
  }
  
  &.primary {
    color: var(--van-primary-color);
  }
  
  &.danger {
    color: #ee0a24;
  }
  
  .van-icon {
    font-size: 14px;
  }
}

.add-section {
  margin-top: 12px;
  padding: 12px 0;
}
</style>
