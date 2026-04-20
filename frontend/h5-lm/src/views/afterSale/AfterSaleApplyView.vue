<template>
  <div class="after-sale-apply-page">
    <div class="scroll-content">
      <!-- 订单信息 -->
      <div v-if="order" class="order-section">
        <div class="section-header">
          <span class="order-no">订单号：{{ order.order_no }}</span>
          <span class="order-amount">¥{{ order.total_amount }}</span>
        </div>
        <!-- 商品列表 -->
        <div class="products-section">
          <div v-for="item in order.items" :key="item.id" class="product-item">
            <div class="product-image-wrapper">
              <van-image :src="item.product_image" fit="cover" class="product-image">
                <template #error>
                  <div class="image-placeholder">
                    <van-icon name="photo-o" />
                  </div>
                </template>
              </van-image>
            </div>
            <div class="product-info">
              <div class="product-name text-ellipsis">{{ item.product_name }}</div>
              <div class="product-title text-ellipsis" v-if="item.product_title">{{ item.product_title }}</div>
              <div class="product-sku" v-if="item.sku_specs && formatSpecs(item.sku_specs).length">
                <span v-for="(spec, idx) in formatSpecs(item.sku_specs)" :key="idx" class="spec-tag">{{ spec }}</span>
              </div>
              <div class="product-bottom">
                <div class="price-info">
                  <span class="product-price">¥{{ item.unit_price }}</span>
                </div>
                <span class="product-quantity">x{{ item.quantity }}</span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- 售后类型 -->
      <van-cell-group inset class="form-section">
        <van-cell title="售后类型" required />
        <div class="type-options">
          <div
            v-for="type in requestTypes"
            :key="type.value"
            class="type-option"
            :class="{ active: formData.request_type === type.value }"
            @click="formData.request_type = type.value"
          >
            <van-icon :name="type.icon" />
            <span>{{ type.label }}</span>
          </div>
        </div>
      </van-cell-group>

      <!-- 问题描述 -->
      <van-cell-group inset class="form-section">
        <van-field
          v-model="formData.description"
          type="textarea"
          label="问题描述"
          placeholder="请详细描述您遇到的问题，便于我们快速处理"
          rows="4"
          maxlength="500"
          show-word-limit
          required
        />
      </van-cell-group>

      <!-- 上传图片 -->
      <van-cell-group inset class="form-section">
        <van-cell title="上传凭证" label="最多6张图片，单张不超过10MB" />
        <div class="uploader-wrapper">
          <van-uploader
            v-model="fileList"
            :max-count="6"
            :after-read="onAfterRead"
            :before-read="beforeRead"
            multiple
          />
        </div>
      </van-cell-group>
    </div>

    <!-- 底部提交按钮 -->
    <div class="submit-section">
      <van-button type="primary" block round :loading="submitting" @click="handleSubmit">
        提交申请
      </van-button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import type { UploaderFileListItem } from 'vant'
import orderApi from '@/api/order'
import afterSaleApi from '@/api/afterSale'
import { uploadImages } from '@/utils/qiniu'

const route = useRoute()
const router = useRouter()

const orderNo = computed(() => route.query.orderNo as string)

const order = ref<any>(null)
const loading = ref(true)
const submitting = ref(false)
const fileList = ref<UploaderFileListItem[]>([])

const formData = ref({
  request_type: 'return_refund',
  description: ''
})

const formatSpecs = (specs: any): string[] => {
  if (!specs) return []
  if (typeof specs === 'string') return [specs]
  if (typeof specs === 'object') {
    return Object.entries(specs).map(([k, v]) => `${k}: ${v}`)
  }
  return []
}

const requestTypes = [
  { value: 'return_refund', label: '退货退款', icon: 'revoke' },
  { value: 'refund_only', label: '仅退款', icon: 'gold-coin-o' },
  { value: 'exchange', label: '换货', icon: 'exchange' },
  { value: 'reshipment', label: '补发', icon: 'logistics' },
  { value: 'other', label: '其他', icon: 'question-o' }
]

// 加载订单信息
const loadOrder = async () => {
  if (!orderNo.value) {
    showToast('订单号不存在')
    router.back()
    return
  }

  loading.value = true
  try {
    const response = await orderApi.getDetail(orderNo.value)
    if (response.data.success) {
      order.value = response.data.data.order
    }
  } catch (error) {
    console.error('加载订单失败:', error)
    showToast('加载订单失败')
  } finally {
    loading.value = false
  }
}

// 文件上传前校验
const beforeRead = (file: File | File[]) => {
  const files = Array.isArray(file) ? file : [file]
  const validTypes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp']
  
  for (const f of files) {
    if (f.size > 10 * 1024 * 1024) {
      showToast('图片大小不能超过10MB')
      return false
    }
    if (!validTypes.includes(f.type)) {
      showToast('请上传 JPG、PNG、GIF 或 WebP 格式图片')
      return false
    }
  }
  return true
}

// 文件上传后处理
const onAfterRead = async (file: UploaderFileListItem | UploaderFileListItem[]) => {
  const items = Array.isArray(file) ? file : [file]
  const files = items.map(item => item.file as File)
  
  // 设置所有文件为上传中状态
  items.forEach(item => {
    item.status = 'uploading'
    item.message = '上传中...'
  })
  
  try {
    // 批量上传，只获取一次 token
    await uploadImages(files, {
      prefix: 'after-sale',
      imageStyle: 'compressed',
      onProgress: (index, progress) => {
        items[index].message = `${progress.percent}%`
      },
      onComplete: (index, result) => {
        items[index].status = 'done'
        items[index].url = result.url
      },
      onError: (index, error) => {
        items[index].status = 'failed'
        items[index].message = error.message || '上传失败'
      }
    })
  } catch (error: any) {
    // 批量上传失败时，把所有未完成的标记为失败
    items.forEach(item => {
      if (item.status === 'uploading') {
        item.status = 'failed'
        item.message = error.message || '上传失败'
      }
    })
  }
}

// 提交申请
const handleSubmit = async () => {
  if (!formData.value.request_type) {
    showToast('请选择售后类型')
    return
  }

  if (!formData.value.description.trim()) {
    showToast('请输入问题描述')
    return
  }

  submitting.value = true
  try {
    const images = fileList.value
      .filter(f => f.status === 'done' && f.url)
      .map(f => f.url as string)

    const response = await afterSaleApi.create({
      order_no: orderNo.value,
      request_type: formData.value.request_type,
      description: formData.value.description,
      images
    })

    if (response.data.success) {
      showToast('提交成功')
      // 跳转到售后详情
      const ticketNo = response.data.data.ticket?.ticket_no
      if (ticketNo) {
        router.replace({ name: 'after-sale-detail', params: { ticketNo } })
      } else {
        router.replace({ name: 'after-sale-list' })
      }
    } else {
      showToast(response.data.message || '提交失败')
    }
  } catch (error: any) {
    showToast(error?.response?.data?.message || '提交失败')
  } finally {
    submitting.value = false
  }
}

onMounted(() => {
  loadOrder()
})
</script>

<style scoped lang="scss">
.after-sale-apply-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
  padding: 12px;
  padding-bottom: 80px;
}

.order-section {
  background-color: #fff;
  border-radius: 8px;
  padding: 12px;
  margin-bottom: 12px;

  .section-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding-bottom: 12px;
    border-bottom: 1px solid var(--border-color);

    .order-no {
      font-size: 12px;
      color: var(--text-color-secondary);
    }

    .order-amount {
      font-size: 16px;
      font-weight: 600;
      color: var(--danger-color);
    }
  }
}

.products-section {
  padding-top: 4px;
}

.product-item {
  display: flex;
  padding: 12px 0;
  border-bottom: 1px solid var(--border-color);
  
  &:last-child {
    border-bottom: none;
    padding-bottom: 0;
  }
  
  &:first-child {
    padding-top: 8px;
  }
  
  .product-image-wrapper {
    position: relative;
    flex-shrink: 0;
    margin-right: 12px;
  }
  
  .product-image {
    width: 80px;
    height: 80px;
    border-radius: 4px;
  }
  
  .product-info {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    
    .product-name {
      font-size: 14px;
      font-weight: 500;
      margin-bottom: 4px;
      color: var(--text-color);
    }
    
    .product-title {
      font-size: 12px;
      color: var(--text-color-secondary);
      margin-bottom: 4px;
      line-height: 1.4;
    }
    
    .product-sku {
      display: flex;
      flex-wrap: wrap;
      gap: 4px;
      margin-bottom: 4px;

      .spec-tag {
        display: inline-block;
        font-size: 11px;
        color: #666;
        background: #f5f5f5;
        border-radius: 3px;
        padding: 1px 6px;
        line-height: 18px;
      }
    }
    
    .product-bottom {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-top: auto;
      
      .price-info {
        display: flex;
        align-items: center;
        gap: 6px;
      }
      
      .product-price {
        font-size: 14px;
        color: var(--danger-color);
        font-weight: 500;
      }
      
      .product-quantity {
        font-size: 12px;
        color: var(--text-color-secondary);
      }
    }
  }
}

.text-ellipsis-2 {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

.form-section {
  margin-bottom: 12px;
}

.type-options {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  padding: 12px 16px 16px;

  .type-option {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 12px 8px;
    border-radius: 8px;
    background-color: var(--background-color);
    cursor: pointer;
    transition: all 0.2s;
    flex: 0 0 calc(33.33% - 6px);
    box-sizing: border-box;

    .van-icon {
      font-size: 22px;
      color: var(--text-color-secondary);
      margin-bottom: 4px;
    }

    span {
      font-size: 12px;
      color: var(--text-color);
      text-align: center;
    }

    &.active {
      background-color: rgba(var(--primary-color-rgb, 25, 137, 250), 0.1);
      
      .van-icon {
        color: var(--primary-color);
      }

      span {
        color: var(--primary-color);
        font-weight: 500;
      }
    }
  }
}

.uploader-wrapper {
  padding: 12px 16px 16px;
}

.submit-section {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  padding: 12px 16px;
  padding-bottom: calc(12px + env(safe-area-inset-bottom));
  background-color: #fff;
  box-shadow: 0 -2px 8px rgba(0, 0, 0, 0.05);
}

.image-placeholder {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  background-color: #f5f5f5;

  .van-icon {
    font-size: 20px;
    color: #c8c9cc;
  }
}
</style>
