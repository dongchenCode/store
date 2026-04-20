<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div v-if="loading" class="d-flex justify-center py-8">
      <v-progress-circular indeterminate color="primary" />
    </div>

    <template v-else-if="ticket">
      <!-- 头部信息 -->
      <div class="page-header">
        <div class="d-flex justify-space-between align-center">
          <div>
            <div class="d-flex align-center ga-2">
              <h1>工单 {{ ticket.ticket_no }}</h1>
              <v-chip :color="enumsStore.getTicketStatusColor(ticket.status)" variant="tonal">
                {{ ticket.status_text }}
              </v-chip>
            </div>
            <p>{{ ticket.request_type_text }} · 创建于 {{ formatDate(ticket.created_at) }}</p>
          </div>
          <div class="d-flex ga-2">
            <!-- 根据状态显示不同操作按钮 -->
            <template v-if="ticket.status === 'pending'">
              <v-btn color="primary" :loading="actionLoading" @click="handleAccept">
                <v-icon start>mdi-check</v-icon>
                接受工单
              </v-btn>
              <v-btn color="error" variant="outlined" @click="showRejectDialog = true">
                <v-icon start>mdi-close</v-icon>
                拒绝
              </v-btn>
            </template>

            <template v-if="ticket.status === 'processing'">
              <v-btn
                v-if="['return_refund', 'exchange'].includes(ticket.request_type)"
                color="primary"
                :loading="actionLoading"
                @click="handleApproveReturn"
              >
                <v-icon start>mdi-package-variant</v-icon>
                同意退货
              </v-btn>
              <v-btn
                v-if="ticket.request_type === 'refund_only'"
                color="success"
                @click="showRefundDialog = true"
              >
                <v-icon start>mdi-cash-refund</v-icon>
                退款
              </v-btn>
              <v-btn
                v-if="ticket.request_type === 'exchange'"
                color="primary"
                variant="outlined"
                :loading="actionLoading"
                @click="showExchangeDialog = true"
              >
                <v-icon start>mdi-swap-horizontal</v-icon>
                确认换货
              </v-btn>
              <v-btn
                v-if="ticket.request_type === 'reshipment'"
                color="primary"
                :loading="actionLoading"
                @click="handleReship"
              >
                <v-icon start>mdi-truck-delivery</v-icon>
                确认补发
              </v-btn>
            </template>

            <template v-if="ticket.status === 'pending_return'">
              <v-btn color="primary" :loading="actionLoading" @click="handleConfirmReturn">
                <v-icon start>mdi-package-variant-closed-check</v-icon>
                确认收到退货
              </v-btn>
            </template>

            <template v-if="ticket.status === 'returned'">
              <v-btn color="success" @click="showRefundDialog = true">
                <v-icon start>mdi-cash-refund</v-icon>
                退款
              </v-btn>
              <v-btn
                v-if="ticket.request_type === 'exchange'"
                color="primary"
                :loading="actionLoading"
                @click="showExchangeDialog = true"
              >
                <v-icon start>mdi-swap-horizontal</v-icon>
                确认换货
              </v-btn>
            </template>

            <v-btn
              v-if="!['closed', 'cancelled', 'rejected'].includes(ticket.status)"
              color="default"
              variant="outlined"
              @click="showCloseDialog = true"
            >
              <v-icon start>mdi-check-circle</v-icon>
              完结工单
            </v-btn>
          </div>
        </div>
      </div>

      <v-row>
        <!-- 左侧：工单详情 -->
        <v-col cols="8">
          <!-- 诉求描述 -->
          <v-card class="mb-4">
            <v-card-title>诉求描述</v-card-title>
            <v-card-text>
              <p>{{ ticket.description || ticket.reason || '无描述' }}</p>
              <div v-if="ticket.request_amount" class="mt-2">
                <span class="text-grey">申请金额：</span>
                <span class="text-error font-weight-medium">¥{{ Number(ticket.request_amount).toFixed(2) }}</span>
              </div>
              <div v-if="ticket.images && ticket.images.length > 0" class="mt-4">
                <div class="d-flex flex-wrap ga-2">
                  <v-img
                    v-for="(img, idx) in ticket.images"
                    :key="idx"
                    :src="img"
                    width="100"
                    height="100"
                    cover
                    class="rounded cursor-pointer"
                    @click="previewImage(img)"
                  />
                </div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 处理结果 -->
          <v-card v-if="ticket.resolution_type || ticket.refund_amount" class="mb-4">
            <v-card-title>处理结果</v-card-title>
            <v-card-text>
              <v-row>
                <v-col v-if="ticket.resolution_type" cols="6">
                  <div class="text-caption text-grey">处理方式</div>
                  <div class="font-weight-medium">{{ ticket.resolution_type_text }}</div>
                </v-col>
                <v-col v-if="ticket.refund_amount" cols="6">
                  <div class="text-caption text-grey">退款金额</div>
                  <div class="font-weight-medium text-error">¥{{ Number(ticket.refund_amount).toFixed(2) }}</div>
                </v-col>
              </v-row>
              <div v-if="ticket.resolution_note || ticket.reject_reason || ticket.close_reason" class="mt-4">
                <div class="text-caption text-grey">处理说明</div>
                <div>{{ ticket.resolution_note || ticket.reject_reason || ticket.close_reason }}</div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 退货物流信息 -->
          <v-card v-if="ticket.return_info" class="mb-4">
            <v-card-title class="d-flex justify-space-between align-center">
              退货物流
              <v-btn size="small" variant="text" color="primary" :loading="refreshingTracking" @click="handleRefreshTracking">
                <v-icon start>mdi-refresh</v-icon>
                刷新物流
              </v-btn>
            </v-card-title>
            <v-card-text>
              <div class="d-flex align-center ga-4 mb-3">
                <div>
                  <div class="text-caption text-grey">快递公司</div>
                  <div class="font-weight-medium">{{ ticket.return_info.shipping_company_name || ticket.return_info.shipping_company }}</div>
                </div>
                <div>
                  <div class="text-caption text-grey">快递单号</div>
                  <div class="font-weight-medium">{{ ticket.return_info.tracking_number }}</div>
                </div>
                <v-chip v-if="ticket.return_info.tracking_data?.state_text" size="small" :color="trackingStatusColor(ticket.return_info.tracking_data?.state)">
                  {{ ticket.return_info.tracking_data.state_text }}
                </v-chip>
              </div>
              <div v-if="!ticket.return_info.tracking_data?.data?.length" class="text-center text-grey py-2">
                暂无物流轨迹
              </div>
              <v-timeline v-else density="compact" side="end">
                <v-timeline-item
                  v-for="(item, index) in ticket.return_info.tracking_data.data"
                  :key="index"
                  :dot-color="index === 0 ? 'primary' : 'grey-lighten-1'"
                  size="x-small"
                >
                  <div :class="{ 'font-weight-medium': index === 0 }">{{ item.context }}</div>
                  <div class="text-caption text-grey">{{ item.ftime }}</div>
                </v-timeline-item>
              </v-timeline>
              <div v-if="ticket.return_info.tracking_data?.updated_at" class="text-caption text-grey mt-2 text-right">
                更新时间：{{ ticket.return_info.tracking_data.updated_at }}
              </div>
            </v-card-text>
          </v-card>

          <!-- 换货物流信息 -->
          <v-card v-if="ticket.exchange_info" class="mb-4">
            <v-card-title class="d-flex justify-space-between align-center">
              换货物流
              <v-btn size="small" variant="text" color="primary" :loading="refreshingTracking" @click="handleRefreshTracking">
                <v-icon start>mdi-refresh</v-icon>
                刷新物流
              </v-btn>
            </v-card-title>
            <v-card-text>
              <div class="d-flex align-center ga-4 mb-3">
                <div>
                  <div class="text-caption text-grey">快递公司</div>
                  <div class="font-weight-medium">{{ ticket.exchange_info.shipping_company_name || ticket.exchange_info.shipping_company }}</div>
                </div>
                <div>
                  <div class="text-caption text-grey">快递单号</div>
                  <div class="font-weight-medium">{{ ticket.exchange_info.tracking_number }}</div>
                </div>
                <v-chip v-if="ticket.exchange_info.tracking_data?.state_text" size="small" :color="trackingStatusColor(ticket.exchange_info.tracking_data?.state)">
                  {{ ticket.exchange_info.tracking_data.state_text }}
                </v-chip>
              </div>
              <div v-if="!ticket.exchange_info.tracking_data?.data?.length" class="text-center text-grey py-2">
                暂无物流轨迹
              </div>
              <v-timeline v-else density="compact" side="end">
                <v-timeline-item
                  v-for="(item, index) in ticket.exchange_info.tracking_data.data"
                  :key="index"
                  :dot-color="index === 0 ? 'primary' : 'grey-lighten-1'"
                  size="x-small"
                >
                  <div :class="{ 'font-weight-medium': index === 0 }">{{ item.context }}</div>
                  <div class="text-caption text-grey">{{ item.ftime }}</div>
                </v-timeline-item>
              </v-timeline>
              <div v-if="ticket.exchange_info.tracking_data?.updated_at" class="text-caption text-grey mt-2 text-right">
                更新时间：{{ ticket.exchange_info.tracking_data.updated_at }}
              </div>
            </v-card-text>
          </v-card>

          <!-- 处理日志 -->
          <v-card>
            <v-card-title class="d-flex justify-space-between align-center">
              处理记录
              <v-btn size="small" variant="text" color="primary" @click="showCommentDialog = true">
                <v-icon start>mdi-plus</v-icon>
                添加备注
              </v-btn>
            </v-card-title>
            <v-card-text>
              <v-timeline v-if="ticket.logs?.length" side="end" density="compact">
                <v-timeline-item
                  v-for="log in ticket.logs"
                  :key="log.id"
                  :dot-color="getLogColor(log.action)"
                  size="small"
                >
                  <div>
                    <div class="d-flex align-center ga-2">
                      <span class="font-weight-medium">{{ log.operator_name }}</span>
                      <v-chip size="x-small" variant="tonal">{{ log.action_text }}</v-chip>
                      <span class="text-caption text-grey">{{ formatDate(log.created_at) }}</span>
                    </div>
                    <div v-if="log.content || log.remark" class="mt-1 text-body-2">{{ log.content || log.remark }}</div>
                    <div v-if="log.images && log.images.length > 0" class="mt-2 d-flex flex-wrap ga-2">
                      <v-img
                        v-for="(img, idx) in log.images"
                        :key="idx"
                        :src="img"
                        width="60"
                        height="60"
                        cover
                        class="rounded cursor-pointer"
                        @click="previewImage(img)"
                      />
                    </div>
                  </div>
                </v-timeline-item>
              </v-timeline>
              <div v-else class="text-center text-grey py-4">
                暂无处理记录
              </div>
            </v-card-text>
          </v-card>
        </v-col>

        <!-- 右侧：订单信息 -->
        <v-col cols="4">
          <!-- 关联订单 -->
          <v-card class="mb-4">
            <v-card-title>关联订单</v-card-title>
            <v-card-text>
              <div class="mb-2">
                <div class="text-caption text-grey">订单号</div>
                <router-link :to="{ name: 'order-detail', params: { orderNo: ticket.order.order_no } }" class="text-primary">
                  {{ ticket.order.order_no }}
                </router-link>
              </div>
              <div class="mb-2">
                <div class="text-caption text-grey">订单金额</div>
                <div class="font-weight-medium">¥{{ Number(ticket.order.total_amount).toFixed(2) }}</div>
              </div>
              <div>
                <div class="text-caption text-grey">订单状态</div>
                <v-chip size="small" variant="tonal">{{ ticket.order.status_text }}</v-chip>
              </div>
            </v-card-text>
          </v-card>

          <!-- 商户信息 -->
          <v-card class="mb-4">
            <v-card-title>商户信息</v-card-title>
            <v-card-text>
              <div class="mb-2">
                <div class="text-caption text-grey">商户名称</div>
                <router-link v-if="ticket.merchant?.id" :to="{ name: 'merchant-detail', params: { id: ticket.merchant.id } }" class="text-primary font-weight-medium">
                  {{ ticket.merchant?.name || '-' }}
                </router-link>
                <div v-else class="font-weight-medium">{{ ticket.merchant?.name || '-' }}</div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 客户信息 -->
          <v-card class="mb-4">
            <v-card-title>客户信息</v-card-title>
            <v-card-text>
              <div class="mb-2">
                <div class="text-caption text-grey">客户姓名</div>
                <div class="font-weight-medium">{{ ticket.user?.name || '-' }}</div>
              </div>
              <div>
                <div class="text-caption text-grey">联系电话</div>
                <div>{{ ticket.user?.phone || '-' }}</div>
              </div>
            </v-card-text>
          </v-card>

          <!-- 工单信息 -->
          <v-card>
            <v-card-title>工单信息</v-card-title>
            <v-card-text>
              <div class="mb-2">
                <div class="text-caption text-grey">发起方</div>
                <div>{{ ticket.initiator_name || '-' }} ({{ { user: '用户', merchant: '商户', admin: '管理员' }[ticket.initiator_type] || ticket.initiator_type }})</div>
              </div>
              <div v-if="ticket.handler_name" class="mb-2">
                <div class="text-caption text-grey">处理人</div>
                <div>{{ ticket.handler_name }}</div>
              </div>
              <div v-if="ticket.handled_at" class="mb-2">
                <div class="text-caption text-grey">处理时间</div>
                <div>{{ formatDate(ticket.handled_at) }}</div>
              </div>
              <div v-if="ticket.closed_at">
                <div class="text-caption text-grey">完结时间</div>
                <div>{{ formatDate(ticket.closed_at) }}</div>
              </div>
            </v-card-text>
          </v-card>
        </v-col>
      </v-row>
    </template>

    <!-- 拒绝对话框 -->
    <v-dialog v-model="showRejectDialog" max-width="500">
      <v-card>
        <v-card-title>拒绝工单</v-card-title>
        <v-card-text>
          <v-textarea
            v-model="rejectNote"
            label="拒绝原因"
            placeholder="请填写拒绝原因"
            rows="3"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showRejectDialog = false">取消</v-btn>
          <v-btn color="error" :loading="actionLoading" @click="handleReject">确认拒绝</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 退款对话框 -->
    <v-dialog v-model="showRefundDialog" max-width="500">
      <v-card>
        <v-card-title>退款</v-card-title>
        <v-card-text>
          <v-text-field
            v-model.number="refundAmount"
            type="number"
            label="退款金额"
            prefix="¥"
            :hint="`订单金额: ¥${Number(ticket?.order?.total_amount || 0).toFixed(2)}`"
            persistent-hint
          />
          <v-textarea
            v-model="refundNote"
            label="退款说明"
            placeholder="可选"
            rows="2"
            class="mt-4"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showRefundDialog = false">取消</v-btn>
          <v-btn color="success" :loading="actionLoading" @click="handleRefund">确认退款</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 完结对话框 -->
    <v-dialog v-model="showCloseDialog" max-width="500">
      <v-card>
        <v-card-title>完结工单</v-card-title>
        <v-card-text>
          <v-select
            v-model="closeOrderStatus"
            :items="closeOrderStatusOptions"
            item-title="title"
            item-value="value"
            label="订单状态"
            hint="完结工单后将关联订单设为该状态"
            persistent-hint
            class="mb-4"
          />
          <v-textarea
            v-model="closeNote"
            label="备注说明"
            placeholder="可选"
            rows="2"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showCloseDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="actionLoading" @click="handleClose">确认完结</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 添加备注对话框 -->
    <v-dialog v-model="showCommentDialog" max-width="500">
      <v-card>
        <v-card-title>添加备注</v-card-title>
        <v-card-text>
          <v-textarea
            v-model="commentContent"
            label="备注内容"
            placeholder="请输入备注内容"
            rows="3"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showCommentDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="actionLoading" @click="handleComment">提交</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 换货物流对话框 -->
    <v-dialog v-model="showExchangeDialog" max-width="500">
      <v-card>
        <v-card-title>确认换货</v-card-title>
        <v-card-text>
          <v-autocomplete
            v-model="exchangeForm.shipping_company"
            :items="allCompanies"
            item-title="name"
            item-value="code"
            label="物流公司"
            placeholder="搜索或选择物流公司"
            no-data-text="无匹配结果"
            clearable
            class="mb-2"
          >
            <template #selection="{ item }">
              {{ item.raw.name }}
            </template>
          </v-autocomplete>
          <v-text-field
            v-model="exchangeForm.tracking_number"
            label="物流单号"
            placeholder="请输入物流单号"
            :loading="detectingCompany"
            class="mb-2"
            @update:model-value="handleTrackingNoChange"
          />
          <div v-if="detectedCompanies.length > 0" class="mt-n1 mb-2">
            <div class="text-caption text-grey mb-1">识别结果，点击选择：</div>
            <div class="d-flex flex-wrap ga-2">
              <v-chip
                v-for="company in detectedCompanies"
                :key="company.code"
                :color="exchangeForm.shipping_company === company.code ? 'primary' : 'default'"
                :variant="exchangeForm.shipping_company === company.code ? 'elevated' : 'tonal'"
                size="small"
                style="cursor: pointer"
                @click="exchangeForm.shipping_company = company.code"
              >
                {{ company.name }}
              </v-chip>
            </div>
          </div>
          <div v-else-if="detectHint" class="text-caption text-grey mt-n1 mb-2">{{ detectHint }}</div>
          <v-textarea
            v-model="exchangeForm.note"
            label="备注"
            placeholder="可选"
            rows="2"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="showExchangeDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="actionLoading" :disabled="!canSubmitExchange" @click="handleExchange">确认换货</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 图片预览 -->
    <v-dialog v-model="showImagePreview" max-width="800">
      <v-img :src="previewImageUrl" max-height="600" contain />
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute } from 'vue-router'
import { useToastStore } from '@/stores/toast'
import Breadcrumb from '@/components/Breadcrumb.vue'
import {
  getAfterSaleTicket,
  acceptTicket,
  approveReturnTicket,
  confirmReturnTicket,
  refundTicket,
  exchangeTicket,
  reshipTicket,
  rejectTicket,
  closeTicket,
  commentTicket,
  refreshTracking,
  type AfterSaleTicket
} from '@/api/afterSaleTickets'
import { useEnumsStore } from '@/stores/enums'
import expressCompaniesApi, { type ExpressCompany } from '@/api/expressCompanies'
import { debounce } from 'lodash-es'

const route = useRoute()
const toast = useToastStore()
const enumsStore = useEnumsStore()

const loading = ref(true)
const actionLoading = ref(false)
const ticket = ref<AfterSaleTicket | null>(null)

// 对话框状态
const showRejectDialog = ref(false)
const showRefundDialog = ref(false)
const showCloseDialog = ref(false)
const showCommentDialog = ref(false)
const showExchangeDialog = ref(false)
const showImagePreview = ref(false)

// 物流刷新
const refreshingTracking = ref(false)

// 表单数据
const rejectNote = ref('')
const refundAmount = ref(0)
const refundNote = ref('')
const closeNote = ref('')
const closeOrderStatus = ref('')
const commentContent = ref('')
const previewImageUrl = ref('')
const exchangeForm = ref({
  shipping_company: '',
  tracking_number: '',
  note: ''
})
const allCompanies = ref<ExpressCompany[]>([])
const detectedCompanies = ref<ExpressCompany[]>([])
const detectingCompany = ref(false)
const detectHint = ref('')

const canSubmitExchange = computed(() => {
  return exchangeForm.value.shipping_company.trim() !== '' && exchangeForm.value.tracking_number.trim() !== ''
})

const closeOrderStatusOptions = computed(() => {
  const currentStatus = ticket.value?.order?.status
  return enumsStore.orderStatusOptions.filter(s =>
    ['completed', 'cancelled'].includes(s.value) && s.value !== currentStatus
  )
})

const breadcrumbs = computed(() => [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '售后工单', to: { name: 'after-sale-tickets' } },
  { title: ticket.value?.ticket_no || '详情', disabled: true }
])

async function fetchTicket() {
  loading.value = true
  try {
    const ticketId = route.params.id as string
    const { data } = await getAfterSaleTicket(ticketId)
    ticket.value = data.data.ticket
    // 设置默认退款金额
    if (ticket.value) {
      refundAmount.value = ticket.value.request_amount || ticket.value.order?.total_amount || 0
    }
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

function formatDate(date: string) {
  if (!date) return '-'
  return date.slice(0, 10).replace(/-/g, '/') + ' ' + date.slice(11, 16)
}

function getLogColor(action: string) {
  const map: Record<string, string> = {
    create: 'primary',
    created: 'primary',
    accept: 'info',
    accepted: 'info',
    approve_return: 'warning',
    approved_return: 'warning',
    confirm_return: 'info',
    confirmed_return: 'info',
    refund: 'success',
    refunded: 'success',
    exchange: 'success',
    exchanged: 'success',
    reship: 'success',
    reshiped: 'success',
    reject: 'error',
    rejected: 'error',
    close: 'grey',
    closed: 'grey',
    cancel: 'grey',
    cancelled: 'grey',
    comment: 'primary',
    commented: 'primary'
  }
  return map[action] || 'grey'
}

function previewImage(url: string) {
  previewImageUrl.value = url
  showImagePreview.value = true
}

function trackingStatusColor(state?: string) {
  const map: Record<string, string> = {
    '0': 'primary', '1': 'info', '2': 'warning', '3': 'success',
    '4': 'error', '5': 'warning', '6': 'error', '14': 'grey'
  }
  return map[state || ''] || 'grey'
}

async function handleRefreshTracking() {
  refreshingTracking.value = true
  try {
    await refreshTracking(ticket.value!.ticket_no)
    toast.success('已提交刷新请求，请稍后查看')
    setTimeout(() => fetchTicket(), 3000)
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    refreshingTracking.value = false
  }
}

// 操作处理
async function handleAccept() {
  actionLoading.value = true
  try {
    const { data } = await acceptTicket(ticket.value!.ticket_no)
    ticket.value = data.data.ticket
    toast.success('已接受工单')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

async function handleApproveReturn() {
  actionLoading.value = true
  try {
    const { data } = await approveReturnTicket(ticket.value!.ticket_no)
    ticket.value = data.data.ticket
    toast.success('已同意退货')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

async function handleConfirmReturn() {
  actionLoading.value = true
  try {
    const { data } = await confirmReturnTicket(ticket.value!.ticket_no)
    ticket.value = data.data.ticket
    toast.success('已确认收到退货')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

async function handleRefund() {
  if (refundAmount.value <= 0) {
    toast.error('退款金额必须大于0')
    return
  }
  actionLoading.value = true
  try {
    const { data } = await refundTicket(ticket.value!.ticket_no, refundAmount.value, refundNote.value)
    ticket.value = data.data.ticket
    showRefundDialog.value = false
    toast.success('退款成功')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

async function handleExchange() {
  if (!canSubmitExchange.value) return
  actionLoading.value = true
  try {
    const { data } = await exchangeTicket(ticket.value!.ticket_no, exchangeForm.value)
    ticket.value = data.data.ticket
    showExchangeDialog.value = false
    exchangeForm.value = { shipping_company: '', tracking_number: '', note: '' }
    detectedCompanies.value = []
    detectHint.value = ''
    toast.success('已确认换货')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

// 换货 - 加载快递公司列表
async function fetchExpressCompanies() {
  if (allCompanies.value.length > 0) return
  try {
    const { data } = await expressCompaniesApi.list({ per_page: 5000 })
    allCompanies.value = data.data.express_companies
  } catch {
    // 静默失败
  }
}

// 换货 - 自动识别快递公司
const detectCompany = debounce(async (trackingNo: string) => {
  if (!trackingNo || trackingNo.trim().length < 5) {
    detectedCompanies.value = []
    detectHint.value = ''
    return
  }
  detectingCompany.value = true
  try {
    const { data } = await expressCompaniesApi.detect(trackingNo.trim())
    detectedCompanies.value = data.data.companies || []
    if (detectedCompanies.value.length === 0) {
      detectHint.value = '未识别到快递公司，请手动选择'
    } else if (detectedCompanies.value.length === 1 && !exchangeForm.value.shipping_company) {
      exchangeForm.value.shipping_company = detectedCompanies.value[0].code
      detectHint.value = ''
    } else {
      detectHint.value = ''
    }
  } catch {
    detectedCompanies.value = []
    detectHint.value = ''
  } finally {
    detectingCompany.value = false
  }
}, 500)

function handleTrackingNoChange(value: string) {
  detectCompany(value)
}

async function handleReship() {
  actionLoading.value = true
  try {
    const { data } = await reshipTicket(ticket.value!.ticket_no)
    ticket.value = data.data.ticket
    toast.success('已确认补发')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

async function handleReject() {
  if (!rejectNote.value.trim()) {
    toast.error('请填写拒绝原因')
    return
  }
  actionLoading.value = true
  try {
    const { data } = await rejectTicket(ticket.value!.ticket_no, rejectNote.value)
    ticket.value = data.data.ticket
    showRejectDialog.value = false
    toast.success('已拒绝工单')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

async function handleClose() {
  actionLoading.value = true
  try {
    const orderStatus = closeOrderStatus.value || undefined
    const { data } = await closeTicket(ticket.value!.ticket_no, closeNote.value, orderStatus)
    ticket.value = data.data.ticket
    showCloseDialog.value = false
    closeOrderStatus.value = ''
    closeNote.value = ''
    toast.success('工单已完结')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

async function handleComment() {
  if (!commentContent.value.trim()) {
    toast.error('请输入备注内容')
    return
  }
  actionLoading.value = true
  try {
    const { data } = await commentTicket(ticket.value!.ticket_no, commentContent.value)
    ticket.value = data.data.ticket
    showCommentDialog.value = false
    commentContent.value = ''
    toast.success('备注已添加')
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    actionLoading.value = false
  }
}

onMounted(() => {
  fetchTicket()
})

watch(showExchangeDialog, (val) => {
  if (val) {
    fetchExpressCompanies()
    exchangeForm.value = { shipping_company: '', tracking_number: '', note: '' }
    detectedCompanies.value = []
    detectHint.value = ''
  }
})
</script>

<style scoped>
.page-container {
  padding: 20px;
}

.page-header {
  margin-bottom: 20px;
}

.page-header h1 {
  font-size: 24px;
  font-weight: 500;
  margin-bottom: 4px;
}

.page-header p {
  color: #666;
  font-size: 14px;
}

.cursor-pointer {
  cursor: pointer;
}
</style>
