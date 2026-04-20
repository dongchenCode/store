<template>
  <div class="after-sale-detail-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 加载中 -->
      <van-loading v-if="pageLoading" class="page-loading" />

    <template v-else-if="ticket">
      <!-- 状态卡片 -->
      <div class="status-card" :class="ticket.status">
        <div class="status-icon">
          <van-icon :name="getStatusIcon(ticket.status)" />
        </div>
        <div class="status-info">
          <div class="status-text">{{ ticket.status_text }}</div>
          <div class="status-desc">{{ getStatusDesc(ticket.status) }}</div>
        </div>
      </div>

      <!-- 工单信息 -->
      <div class="section-card">
        <div class="section-title">工单信息</div>
        <div class="info-list">
          <div class="info-item">
            <span class="label">工单编号</span>
            <span class="value">{{ ticket.ticket_no }}</span>
          </div>
          <div class="info-item">
            <span class="label">诉求类型</span>
            <span class="value">{{ ticket.request_type_text }}</span>
          </div>
          <div class="info-item">
            <span class="label">申请原因</span>
            <span class="value">{{ ticket.reason }}</span>
          </div>
          <div class="info-item" v-if="ticket.description">
            <span class="label">详细描述</span>
            <span class="value">{{ ticket.description }}</span>
          </div>
          <div class="info-item" v-if="ticket.refund_amount">
            <span class="label">退款金额</span>
            <span class="value refund-amount">¥{{ ticket.refund_amount }}</span>
          </div>
          <div class="info-item">
            <span class="label">申请时间</span>
            <span class="value">{{ ticket.created_at }}</span>
          </div>
        </div>

        <!-- 凭证图片 -->
        <div class="evidence-images" v-if="ticket.images && ticket.images.length > 0">
          <div class="images-title">凭证图片</div>
          <div class="images-grid">
            <van-image
              v-for="(img, index) in ticket.images"
              :key="index"
              :src="img"
              fit="cover"
              class="evidence-image"
              @click="previewImage(Number(index))"
            />
          </div>
        </div>
      </div>

      <!-- 退货信息 -->
      <div class="section-card" v-if="ticket.return_info">
        <div class="section-title">退货信息</div>
        <div class="info-list">
          <div class="info-item">
            <span class="label">物流公司</span>
            <span class="value">{{ ticket.return_info.shipping_company_name }}</span>
          </div>
          <div class="info-item">
            <span class="label">物流单号</span>
            <span class="value">{{ ticket.return_info.tracking_number }}</span>
          </div>
          <div class="info-item" v-if="ticket.return_info.returned_at">
            <span class="label">寄回时间</span>
            <span class="value">{{ ticket.return_info.returned_at }}</span>
          </div>
          <div class="info-item" v-if="ticket.return_info.tracking_data?.state_text">
            <span class="label">物流状态</span>
            <van-tag :type="trackingTagType(ticket.return_info.tracking_data?.state)" size="medium">{{ ticket.return_info.tracking_data.state_text }}</van-tag>
          </div>
        </div>
        <!-- 退货物流轨迹 -->
        <div class="tracking-toggle" v-if="ticket.return_info.tracking_data?.data?.length" @click="showReturnTracking = !showReturnTracking">
          <span>物流轨迹（{{ ticket.return_info.tracking_data.data.length }}条）</span>
          <van-icon :name="showReturnTracking ? 'arrow-up' : 'arrow-down'" />
        </div>
        <div class="tracking-timeline" v-show="showReturnTracking" v-if="ticket.return_info.tracking_data?.data?.length">
          <van-steps direction="vertical" :active="0" active-color="#07c160">
            <van-step v-for="(record, idx) in ticket.return_info.tracking_data.data" :key="idx">
              <div class="tracking-item">
                <div class="tracking-time">{{ record.ftime || record.time }}</div>
                <div class="tracking-content">{{ record.context }}</div>
              </div>
            </van-step>
          </van-steps>
        </div>
        <div v-else-if="ticket.return_info.tracking_number" class="no-tracking">暂无物流轨迹</div>
      </div>

      <!-- 换货物流信息 -->
      <div class="section-card" v-if="ticket.exchange_info">
        <div class="section-title">换货物流</div>
        <div class="info-list">
          <div class="info-item">
            <span class="label">物流公司</span>
            <span class="value">{{ ticket.exchange_info.shipping_company_name }}</span>
          </div>
          <div class="info-item">
            <span class="label">物流单号</span>
            <span class="value">{{ ticket.exchange_info.tracking_number }}</span>
          </div>
          <div class="info-item" v-if="ticket.exchange_info.shipped_at">
            <span class="label">发货时间</span>
            <span class="value">{{ ticket.exchange_info.shipped_at }}</span>
          </div>
          <div class="info-item" v-if="ticket.exchange_info.tracking_data?.state_text">
            <span class="label">物流状态</span>
            <van-tag :type="trackingTagType(ticket.exchange_info.tracking_data?.state)" size="medium">{{ ticket.exchange_info.tracking_data.state_text }}</van-tag>
          </div>
        </div>
        <!-- 换货物流轨迹 -->
        <div class="tracking-toggle" v-if="ticket.exchange_info.tracking_data?.data?.length" @click="showExchangeTracking = !showExchangeTracking">
          <span>物流轨迹（{{ ticket.exchange_info.tracking_data.data.length }}条）</span>
          <van-icon :name="showExchangeTracking ? 'arrow-up' : 'arrow-down'" />
        </div>
        <div class="tracking-timeline" v-show="showExchangeTracking" v-if="ticket.exchange_info.tracking_data?.data?.length">
          <van-steps direction="vertical" :active="0" active-color="#07c160">
            <van-step v-for="(record, idx) in ticket.exchange_info.tracking_data.data" :key="idx">
              <div class="tracking-item">
                <div class="tracking-time">{{ record.ftime || record.time }}</div>
                <div class="tracking-content">{{ record.context }}</div>
              </div>
            </van-step>
          </van-steps>
        </div>
        <div v-else-if="ticket.exchange_info.tracking_number" class="no-tracking">暂无物流轨迹</div>
      </div>

      <!-- 处理结果 -->
      <div class="section-card" v-if="ticket.resolution_type">
        <div class="section-title">处理结果</div>
        <div class="info-list">
          <div class="info-item">
            <span class="label">处理方式</span>
            <span class="value">{{ ticket.resolution_type_text }}</span>
          </div>
          <div class="info-item" v-if="ticket.resolution_note">
            <span class="label">处理备注</span>
            <span class="value">{{ ticket.resolution_note }}</span>
          </div>
        </div>
      </div>

      <!-- 订单信息 -->
      <div class="section-card">
        <div class="section-title">订单信息</div>
        <div class="order-items">
          <div v-for="item in ticket.order.items" :key="item.id" class="order-item">
            <van-image :src="item.product_image" fit="cover" class="item-image">
              <template #error>
                <div class="image-placeholder">
                  <van-icon name="photo-o" />
                </div>
              </template>
            </van-image>
            <div class="item-info">
              <div class="item-name text-ellipsis">{{ item.product_name }}</div>
              <div class="item-title text-ellipsis" v-if="item.product_title">{{ item.product_title }}</div>
              <div class="item-sku" v-if="item.sku_specs && formatSpecs(item.sku_specs).length">
                <span v-for="(spec, idx) in formatSpecs(item.sku_specs)" :key="idx" class="spec-tag">{{ spec }}</span>
              </div>
              <div class="item-bottom">
                <span class="item-price">¥{{ item.unit_price }}</span>
                <span class="item-quantity">x{{ item.quantity }}</span>
              </div>
            </div>
          </div>
        </div>
        <div class="order-footer">
          <span>订单号：{{ ticket.order.order_no }}</span>
          <span>订单金额：¥{{ ticket.order.total_amount }}</span>
        </div>
      </div>

      <!-- 工单日志 -->
      <div class="section-card" v-if="ticket.logs && ticket.logs.length > 0">
        <div class="section-title">处理记录</div>
        <div class="timeline">
          <div v-for="log in ticket.logs" :key="log.id" class="timeline-item">
            <div class="timeline-dot"></div>
            <div class="timeline-content">
              <div class="log-action">{{ log.action }}</div>
              <div class="log-content" v-if="log.content">{{ log.content }}</div>
              <div class="log-meta">
                <span>{{ log.operator_name }}</span>
                <span>{{ log.created_at }}</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </template>

    <!-- 错误状态 -->
    <van-empty v-else description="工单不存在" />
    </div>

    <!-- 底部操作栏 -->
    <div class="action-section" v-if="ticket && showBottomBar">
      <van-button
        v-if="canCancel"
        plain
        @click="handleCancel"
      >
        取消售后
      </van-button>
      <van-button
        v-if="ticket.status === 'pending_return'"
        type="primary"
        @click="showReturnDialog = true"
      >
        填写退货物流
      </van-button>
    </div>

    <!-- 退货物流弹窗 -->
    <van-popup
      v-model:show="showReturnDialog"
      position="bottom"
      round
      :style="{ maxHeight: '80%' }"
    >
      <div class="return-form">
        <div class="form-header">
          <span class="form-title">填写退货物流</span>
          <van-icon name="cross" class="form-close" @click="showReturnDialog = false" />
        </div>
        <van-form @submit="handleSubmitReturn">
          <van-field
            v-model="returnForm.tracking_number"
            label="物流单号"
            placeholder="请输入物流单号"
            :rules="[{ required: true, message: '请输入物流单号' }]"
            @update:model-value="handleTrackingNoInput"
          />
          <van-field
            v-if="detectedCompanyName"
            :model-value="detectedCompanyName"
            label="物流公司"
            readonly
          />
          <div v-if="detectedCompanies.length > 1 && !returnForm.shipping_company" class="detect-select">
            <div class="detect-select-label">识别到多个快递公司，请点击选择：</div>
            <div class="detect-select-tags">
              <van-tag
                v-for="company in detectedCompanies"
                :key="company.code"
                size="medium"
                plain
                type="primary"
                class="detect-tag"
                @click="selectCompany(company)"
              >
                {{ company.name }}
              </van-tag>
            </div>
          </div>
          <div v-if="detectingCompany" class="detect-hint">
            <van-loading size="14px" />
            <span>正在识别快递公司...</span>
          </div>
          <div v-else-if="detectError" class="detect-hint detect-error">
            <van-icon name="warning-o" />
            <span>{{ detectError }}</span>
          </div>
          <div class="form-actions">
            <van-button block round type="primary" native-type="submit" :loading="submitting">
              提交
            </van-button>
          </div>
        </van-form>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { useRoute } from 'vue-router'
import { showImagePreview, showConfirmDialog, showToast } from 'vant'
import afterSaleApi from '@/api/afterSale'
import expressCompaniesApi from '@/api/expressCompanies'
import { debounce } from 'lodash-es'

const route = useRoute()

const pageLoading = ref(true)
const ticket = ref<any>(null)
const showReturnDialog = ref(false)
const submitting = ref(false)
const showReturnTracking = ref(false)
const showExchangeTracking = ref(false)

const formatSpecs = (specs: any): string[] => {
  if (!specs) return []
  if (typeof specs === 'string') return [specs]
  if (typeof specs === 'object') {
    return Object.entries(specs).map(([k, v]) => `${k}: ${v}`)
  }
  return []
}

const returnForm = ref({
  shipping_company: '',
  tracking_number: ''
})
const detectedCompanyName = ref('')
const detectedCompanies = ref<{ code: string; name: string }[]>([])
const detectingCompany = ref(false)
const detectError = ref('')

// 是否可取消
const canCancel = computed(() => {
  return ['pending', 'processing', 'pending_return'].includes(ticket.value?.status)
})

// 是否显示底部操作栏
const showBottomBar = computed(() => {
  return ticket.value?.status === 'pending_return' || canCancel.value
})

const getStatusIcon = (status: string) => {
  const iconMap: Record<string, string> = {
    pending: 'clock-o',
    processing: 'underway-o',
    pending_return: 'logistics',
    returned: 'logistics',
    exchanged: 'success',
    refunded: 'success',
    closed: 'passed',
    cancelled: 'close',
    rejected: 'cross'
  }
  return iconMap[status] || 'info-o'
}

const getStatusDesc = (status: string) => {
  const descMap: Record<string, string> = {
    pending: '您的售后申请已提交，等待商家处理',
    processing: '商家正在处理您的售后申请',
    pending_return: '请将商品寄回，并填写物流信息',
    returned: '商品已寄回，等待商家确认',
    exchanged: '换货完成',
    refunded: '退款已到账，请注意查收',
    closed: '售后工单已完结',
    cancelled: '售后申请已取消',
    rejected: '很抱歉，您的售后申请被拒绝'
  }
  return descMap[status] || ''
}

type TagType = 'default' | 'primary' | 'success' | 'warning' | 'danger'

const trackingTagType = (state?: string): TagType => {
  const map: Record<string, TagType> = {
    '0': 'primary', '1': 'primary', '2': 'warning', '3': 'success',
    '4': 'danger', '5': 'primary', '6': 'danger', '14': 'default'
  }
  return map[state || ''] || 'default'
}

const previewImage = (index: number) => {
  if (ticket.value?.images) {
    showImagePreview({
      images: ticket.value.images,
      startPosition: index
    })
  }
}

// 提交退货物流
const handleSubmitReturn = async () => {
  if (!returnForm.value.shipping_company) {
    showToast('请输入正确的物流单号以识别快递公司')
    return
  }
  submitting.value = true
  try {
    const ticketNo = route.params.ticketNo as string
    const response = await afterSaleApi.submitReturn(ticketNo, returnForm.value)
    if (response.data.success) {
      showToast('提交成功')
      showReturnDialog.value = false
      returnForm.value = { shipping_company: '', tracking_number: '' }
      detectedCompanyName.value = ''
      detectedCompanies.value = []
      detectError.value = ''
      loadTicket()
    }
  } catch (error) {
    console.error('提交退货物流失败:', error)
    showToast('提交失败，请重试')
  } finally {
    submitting.value = false
  }
}

// 根据物流单号自动识别快递公司
const detectCompany = debounce(async (trackingNo: string) => {
  if (!trackingNo || trackingNo.trim().length < 5) {
    returnForm.value.shipping_company = ''
    detectedCompanyName.value = ''
    detectError.value = ''
    return
  }
  detectingCompany.value = true
  detectError.value = ''
  try {
    const { data } = await expressCompaniesApi.detect(trackingNo.trim())
    const companies = data.data.companies || []
    if (companies.length === 1) {
      returnForm.value.shipping_company = companies[0].code
      detectedCompanyName.value = companies[0].name
      detectedCompanies.value = []
      detectError.value = ''
    } else if (companies.length > 1) {
      // 多个结果，让用户选择
      detectedCompanies.value = companies
      returnForm.value.shipping_company = ''
      detectedCompanyName.value = ''
      detectError.value = ''
    } else {
      returnForm.value.shipping_company = ''
      detectedCompanyName.value = ''
      detectedCompanies.value = []
      detectError.value = '物流单号有误，无法识别快递公司，请核对后重新输入'
    }
  } catch {
    returnForm.value.shipping_company = ''
    detectedCompanyName.value = ''
    detectedCompanies.value = []
    detectError.value = '识别失败，请稍后重试'
  } finally {
    detectingCompany.value = false
  }
}, 500)

const handleTrackingNoInput = (value: string) => {
  // 输入变化时清空之前的识别结果
  returnForm.value.shipping_company = ''
  detectedCompanyName.value = ''
  detectedCompanies.value = []
  detectError.value = ''
  detectCompany(value)
}

const selectCompany = (company: { code: string; name: string }) => {
  returnForm.value.shipping_company = company.code
  detectedCompanyName.value = company.name
  detectedCompanies.value = []
}

// 取消售后
const handleCancel = async () => {
  try {
    await showConfirmDialog({
      title: '取消售后',
      message: '确定要取消本次售后申请吗？'
    })
    const ticketNo = route.params.ticketNo as string
    const response = await afterSaleApi.cancel(ticketNo)
    if (response.data.success) {
      showToast('已取消')
      loadTicket()
    }
  } catch {
    // 用户取消确认，不处理
  }
}

const loadTicket = async () => {
  pageLoading.value = true
  ticket.value = null
  try {
    const ticketNo = route.params.ticketNo as string
    const response = await afterSaleApi.getDetail(ticketNo)
    if (response.data.success) {
      ticket.value = response.data.data
    }
  } catch (error) {
    console.error('加载工单失败:', error)
  } finally {
    pageLoading.value = false
  }
}

// 监听路由参数变化
watch(() => route.params.ticketNo, (newTicketNo) => {
  if (newTicketNo) {
    loadTicket()
  }
}, { immediate: true })
</script>

<style scoped lang="scss">
.after-sale-detail-page {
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
  padding-bottom: calc(70px + constant(safe-area-inset-bottom));
  padding-bottom: calc(70px + env(safe-area-inset-bottom));
}

.page-loading {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 200px;
}

.status-card {
  display: flex;
  align-items: center;
  padding: 20px 16px;
  background: linear-gradient(135deg, var(--primary-color), #66b3ff);
  color: #fff;

  &.pending,
  &.processing {
    background: linear-gradient(135deg, #ff9800, #ffb74d);
  }

  &.rejected,
  &.cancelled {
    background: linear-gradient(135deg, #9e9e9e, #bdbdbd);
  }

  &.exchanged,
  &.refunded,
  &.closed {
    background: linear-gradient(135deg, #4caf50, #81c784);
  }

  .status-icon {
    width: 48px;
    height: 48px;
    border-radius: 50%;
    background: rgba(255, 255, 255, 0.2);
    display: flex;
    align-items: center;
    justify-content: center;
    margin-right: 12px;

    .van-icon {
      font-size: 24px;
    }
  }

  .status-info {
    flex: 1;

    .status-text {
      font-size: 18px;
      font-weight: 500;
      margin-bottom: 4px;
    }

    .status-desc {
      font-size: 13px;
      opacity: 0.9;
    }
  }
}

.section-card {
  background: #fff;
  margin: 12px;
  border-radius: 8px;
  padding: 16px;

  .section-title {
    font-size: 15px;
    font-weight: 500;
    color: var(--text-color);
    margin-bottom: 12px;
    padding-bottom: 12px;
    border-bottom: 1px solid var(--border-color);
  }
}

.info-list {
  .info-item {
    display: flex;
    padding: 8px 0;

    .label {
      width: 80px;
      font-size: 13px;
      color: var(--text-color-secondary);
      flex-shrink: 0;
    }

    .value {
      flex: 1;
      font-size: 13px;
      color: var(--text-color);
    }

    .refund-amount {
      color: var(--danger-color);
      font-weight: 500;
    }
  }
}

.evidence-images {
  margin-top: 12px;
  padding-top: 12px;
  border-top: 1px solid var(--border-color);

  .images-title {
    font-size: 13px;
    color: var(--text-color-secondary);
    margin-bottom: 8px;
  }

  .images-grid {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 8px;

    .evidence-image {
      width: 100%;
      aspect-ratio: 1;
      border-radius: 4px;
    }
  }
}

.order-items {
  .order-item {
    display: flex;
    padding: 12px 0;
    border-bottom: 1px solid var(--border-color);

    &:last-child {
      border-bottom: none;
    }

    .item-image {
      width: 80px;
      height: 80px;
      border-radius: 4px;
      flex-shrink: 0;
      margin-right: 12px;
    }

    .item-info {
      flex: 1;
      min-width: 0;
      display: flex;
      flex-direction: column;

      .item-name {
        font-size: 14px;
        font-weight: 500;
        color: var(--text-color);
        margin-bottom: 4px;
      }

      .item-title {
        font-size: 12px;
        color: var(--text-color-secondary);
        margin-bottom: 4px;
      }

      .item-sku {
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

      .item-bottom {
        display: flex;
        justify-content: space-between;
        align-items: center;
        margin-top: auto;

        .item-price {
          font-size: 14px;
          color: var(--danger-color);
          font-weight: 500;
        }

        .item-quantity {
          font-size: 12px;
          color: var(--text-color-secondary);
        }
      }
    }
  }
}

.order-footer {
  display: flex;
  justify-content: space-between;
  padding-top: 12px;
  font-size: 12px;
  color: var(--text-color-secondary);
}

.timeline {
  .timeline-item {
    display: flex;
    padding-left: 16px;
    position: relative;

    &:not(:last-child) {
      padding-bottom: 16px;

      &::before {
        content: '';
        position: absolute;
        left: 5px;
        top: 12px;
        bottom: 0;
        width: 1px;
        background: var(--border-color);
      }
    }

    .timeline-dot {
      position: absolute;
      left: 0;
      top: 4px;
      width: 10px;
      height: 10px;
      border-radius: 50%;
      background: var(--primary-color);
    }

    .timeline-content {
      flex: 1;

      .log-action {
        font-size: 14px;
        color: var(--text-color);
        margin-bottom: 4px;
      }

      .log-content {
        font-size: 13px;
        color: var(--text-color-secondary);
        margin-bottom: 4px;
      }

      .log-meta {
        display: flex;
        gap: 12px;
        font-size: 12px;
        color: var(--text-color-secondary);
      }
    }
  }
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

.text-ellipsis {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.text-ellipsis-2 {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

.action-section {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  padding: 12px;
  padding-bottom: calc(12px + constant(safe-area-inset-bottom));
  padding-bottom: calc(12px + env(safe-area-inset-bottom));
  background-color: #fff;
  display: flex;
  justify-content: flex-end;
  gap: 12px;
  box-shadow: 0 -2px 10px rgba(0, 0, 0, 0.05);
}

.return-form {
  padding: 16px;

  .form-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin-bottom: 16px;

    .form-title {
      font-size: 16px;
      font-weight: 500;
      color: var(--text-color);
    }

    .form-close {
      font-size: 20px;
      color: var(--text-color-secondary);
    }
  }

  .form-actions {
    padding: 16px 0;
  }

  .detect-hint {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 8px 16px;
    font-size: 13px;
    color: var(--text-color-secondary);

    &.detect-error {
      color: var(--danger-color);
    }
  }

  .detect-select {
    padding: 8px 16px;

    .detect-select-label {
      font-size: 13px;
      color: var(--text-color-secondary);
      margin-bottom: 8px;
    }

    .detect-select-tags {
      display: flex;
      flex-wrap: wrap;
      gap: 8px;
    }

    .detect-tag {
      cursor: pointer;
    }
  }
}

.tracking-toggle {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 10px 0;
  margin-top: 8px;
  border-top: 1px solid var(--border-color);
  font-size: 13px;
  color: var(--primary-color, #07c160);
  cursor: pointer;

  .van-icon {
    font-size: 14px;
  }
}

.tracking-timeline {
  padding-top: 4px;

  .tracking-item {
    .tracking-time {
      font-size: 12px;
      color: var(--text-color-secondary);
    }
    .tracking-content {
      font-size: 13px;
      color: var(--text-color);
      line-height: 1.5;
    }
  }
}

.no-tracking {
  text-align: center;
  padding: 12px 0;
  font-size: 13px;
  color: var(--text-color-secondary);
}
</style>
