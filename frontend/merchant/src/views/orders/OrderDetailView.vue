<template>
  <div class="page-container">
    <Breadcrumb :items="breadcrumbs" />

    <div class="page-header">
      <div class="d-flex justify-space-between align-center">
        <div>
          <h1>订单详情</h1>
          <p>订单号：{{ order?.order_no }}</p>
        </div>
        <div class="d-flex ga-2">
          <v-btn
            v-if="order && canCompleteOrder"
            color="success"
            prepend-icon="mdi-check-circle"
            @click="completeDialog = true"
          >
            完成订单
          </v-btn>
          <v-btn
            v-if="order && canCreateTicket"
            color="warning"
            prepend-icon="mdi-headset"
            @click="openCreateTicketDialog"
          >
            发起售后
          </v-btn>
        </div>
      </div>
    </div>

    <div v-if="loading" class="text-center py-8">
      <v-progress-circular indeterminate />
    </div>

    <template v-else-if="order">
      <v-row>
        <v-col cols="12" md="8">
          <v-card class="mb-4">
            <v-card-title>商品信息</v-card-title>
            <v-card-text>
              <v-table density="comfortable">
                <thead>
                  <tr>
                    <th>商品</th>
                    <th>规格</th>
                    <th>单价</th>
                    <th>数量</th>
                    <th>小计</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="item in order.items" :key="item.id">
                    <td>
                      <div class="d-flex align-center py-2">
                        <v-avatar v-if="item.product_image" size="48" rounded class="mr-3">
                          <v-img :src="item.product_image" />
                        </v-avatar>
                        <div>
                          <div class="d-flex align-center flex-wrap gap-1">
                            <span class="font-weight-medium">{{ item.product_name }}</span>
                            <v-chip
                              v-if="item.on_promotion"
                              size="x-small"
                              color="error"
                            >
                              {{ item.promotion_tag || '促销' }}
                            </v-chip>
                            <v-chip
                              v-if="item.venue_discount_snapshot"
                              size="x-small"
                              color="purple"
                              variant="tonal"
                            >
                              {{ item.venue_discount_snapshot.venue_name }}
                              <template v-if="item.venue_discount_snapshot.discount_description">
                                ({{ item.venue_discount_snapshot.discount_description }})
                              </template>
                            </v-chip>
                            <v-chip
                              v-if="item.coupon_discount && item.coupon_discount > 0"
                              size="x-small"
                              color="orange"
                              variant="tonal"
                            >
                              券减¥{{ item.coupon_discount.toFixed(2) }}
                            </v-chip>
                          </div>
                          <div class="text-caption text-grey">ID: {{ item.product_id }}</div>
                        </div>
                      </div>
                    </td>
                    <td>
                      <div v-if="item.sku_specs && Object.keys(item.sku_specs).length" class="d-flex flex-wrap ga-1">
                        <v-chip
                          v-for="(value, key) in item.sku_specs"
                          :key="key"
                          size="x-small"
                          variant="tonal"
                        >
                          {{ key }}: {{ value }}
                        </v-chip>
                      </div>
                      <span v-else class="text-grey">-</span>
                    </td>
                    <td>
                      <div>¥{{ Number(item.unit_price).toFixed(2) }}</div>
                      <div v-if="item.on_promotion && item.original_price" class="text-caption text-grey text-decoration-line-through">
                        ¥{{ Number(item.original_price).toFixed(2) }}
                      </div>
                      <v-chip v-if="item.discount_rate" color="error" size="x-small" variant="tonal">
                        {{ item.discount_rate }}折
                      </v-chip>
                    </td>
                    <td>{{ item.quantity }}</td>
                    <td class="font-weight-medium">
                      <div class="text-error">¥{{ Number(item.final_price ?? item.total_price).toFixed(2) }}</div>
                      <div v-if="item.final_price && item.final_price < item.total_price" class="text-caption text-grey text-decoration-line-through">
                        ¥{{ Number(item.total_price).toFixed(2) }}
                      </div>
                    </td>
                  </tr>
                </tbody>
              </v-table>
            </v-card-text>
          </v-card>

          <v-card>
            <v-card-title>收货信息</v-card-title>
            <v-card-text v-if="order.shipping_address">
              <div class="d-flex">
                <v-icon class="mr-2" color="grey">mdi-account</v-icon>
                <span>{{ order.shipping_address.name }} {{ order.shipping_address.phone }}</span>
              </div>
              <div class="d-flex mt-2">
                <v-icon class="mr-2" color="grey">mdi-map-marker</v-icon>
                <span>{{ order.shipping_address.full_address }}</span>
              </div>
              <template v-if="order.status === 'shipped' || order.status === 'completed'">
                <v-divider class="my-4" />
                <div v-if="order.shipping_type === 'virtual'" class="d-flex align-center">
                  <v-chip color="purple" size="small" class="mr-2">虚拟发货</v-chip>
                  <span class="text-grey">已于 {{ formatDate(order.shipped_at) }} 发货</span>
                </div>
                <template v-else-if="order.shipments && order.shipments.length > 0">
                  <div class="d-flex">
                    <v-icon class="mr-2" color="grey">mdi-truck</v-icon>
                    <span>{{ order.shipments[0].shipping_company_name || order.shipments[0].shipping_company }} {{ order.shipments[0].shipping_no }}</span>
                    <v-chip v-if="order.shipments.length > 1" size="x-small" class="ml-2" color="info">
                      共 {{ order.shipments.length }} 个包裹
                    </v-chip>
                  </div>
                  <div class="text-caption text-grey mt-1 ml-8">
                    发货时间：{{ formatDate(order.shipped_at) }}
                  </div>
                </template>
                <template v-else>
                  <div class="d-flex align-center">
                    <v-icon class="mr-2" color="grey">mdi-truck</v-icon>
                    <span class="text-grey">已于 {{ formatDate(order.shipped_at) }} 发货</span>
                  </div>
                </template>
              </template>
            </v-card-text>
          </v-card>

          <!-- 物流跟踪 -->
          <v-card v-if="order.shipping_type === 'physical' && (order.status === 'shipped' || order.status === 'received' || order.status === 'completed')" class="mt-4">
            <v-card-title class="d-flex align-center justify-space-between">
              <div class="d-flex align-center">
                <v-icon class="mr-2" size="small">mdi-map-marker-path</v-icon>
                物流跟踪
                <v-chip v-if="logistics.shipments.length > 0" size="x-small" class="ml-2" color="primary">
                  {{ logistics.shipments.length }} 个包裹
                </v-chip>
              </div>
              <div class="d-flex align-center ga-1">
                <v-btn
                  v-if="order.status === 'shipped'"
                  size="small"
                  variant="tonal"
                  color="primary"
                  prepend-icon="mdi-plus"
                  @click="addShipmentDialog = true"
                >
                  添加包裹
                </v-btn>
                <v-btn icon="mdi-refresh" size="x-small" variant="text" :loading="logistics.loading" @click="fetchLogistics">
                  <v-icon>mdi-refresh</v-icon>
                </v-btn>
              </div>
            </v-card-title>
            <v-card-text>
              <div v-if="logistics.loading && logistics.shipments.length === 0" class="text-center py-4">
                <v-progress-circular indeterminate size="24" />
              </div>
              <div v-else-if="logistics.shipments.length === 0" class="text-center text-grey py-4">
                暂无物流信息
              </div>
              <div v-else class="shipments-list">
                <v-expansion-panels v-model="expandedShipment" variant="accordion">
                  <v-expansion-panel v-for="(shipment, shipmentIndex) in logistics.shipments" :key="shipment.id">
                    <v-expansion-panel-title>
                      <div class="d-flex align-center flex-grow-1">
                        <v-icon size="small" class="mr-2">mdi-package-variant-closed</v-icon>
                        <div>
                          <div class="font-weight-medium">
                            包裹 {{ shipmentIndex + 1 }}：{{ shipment.shipping_company_name || shipment.shipping_company }}
                          </div>
                          <div class="text-caption text-grey">{{ shipment.shipping_no }}</div>
                        </div>
                        <v-chip 
                          v-if="shipment.tracking_data?.state_text" 
                          size="x-small" 
                          class="ml-auto mr-2" 
                          :color="logisticsStatusColor(shipment.tracking_data?.state)"
                        >
                          {{ shipment.tracking_data.state_text }}
                        </v-chip>
                        <v-btn
                          v-if="order.status === 'shipped'"
                          icon="mdi-delete-outline"
                          size="x-small"
                          variant="text"
                          color="error"
                          :class="{ 'ml-auto': !shipment.tracking_data?.state_text, 'ml-1': shipment.tracking_data?.state_text }"
                          @click.stop="handleDeleteShipment(shipment)"
                        />
                      </div>
                    </v-expansion-panel-title>
                    <v-expansion-panel-text>
                      <div v-if="shipment.remark" class="text-caption text-grey mb-2">
                        备注：{{ shipment.remark }}
                      </div>
                      <div v-if="!shipment.tracking_data || !shipment.tracking_data.data || shipment.tracking_data.data.length === 0" class="text-center text-grey py-2">
                        暂无物流轨迹
                      </div>
                      <v-timeline v-else density="compact" side="end">
                        <v-timeline-item
                          v-for="(item, index) in shipment.tracking_data.data"
                          :key="index"
                          :dot-color="index === 0 ? 'primary' : 'grey-lighten-1'"
                          size="x-small"
                        >
                          <div :class="{ 'font-weight-medium': index === 0 }">
                            {{ item.context }}
                          </div>
                          <div class="text-caption text-grey">{{ item.ftime }}</div>
                        </v-timeline-item>
                      </v-timeline>
                      <div v-if="shipment.tracking_data?.updated_at" class="text-caption text-grey mt-2 text-right">
                        更新时间：{{ shipment.tracking_data.updated_at }}
                      </div>
                    </v-expansion-panel-text>
                  </v-expansion-panel>
                </v-expansion-panels>
              </div>
            </v-card-text>
          </v-card>

          <!-- 售后工单 -->
          <v-card v-if="order.after_sale_tickets && order.after_sale_tickets.length > 0" class="mt-4">
            <v-card-title class="d-flex align-center">
              <v-icon class="mr-2" size="small">mdi-headset</v-icon>
              售后工单
              <v-chip size="x-small" class="ml-2">{{ order.after_sale_tickets.length }}</v-chip>
            </v-card-title>
            <v-card-text>
              <div class="ticket-list">
                <router-link
                  v-for="ticket in order.after_sale_tickets"
                  :key="ticket.id"
                  :to="{ name: 'after-sale-ticket-detail', params: { id: ticket.ticket_no } }"
                  class="ticket-card"
                >
                  <div class="ticket-header">
                    <div class="ticket-type">
                      <v-avatar :color="enumsStore.getTicketStatusColor(ticket.status)" size="28" variant="tonal">
                        <v-icon size="14">{{ ticketTypeIcon(ticket.request_type) }}</v-icon>
                      </v-avatar>
                      <span class="ml-2 font-weight-medium">{{ ticket.request_type_text }}</span>
                    </div>
                    <v-chip 
                      :color="enumsStore.getTicketStatusColor(ticket.status)" 
                      size="small" 
                      variant="tonal"
                    >
                      {{ ticket.status_text }}
                    </v-chip>
                  </div>
                  <div class="ticket-body">
                    <div class="ticket-time">
                      <span class="text-grey">创建时间</span>
                      <span>{{ formatDate(ticket.created_at) }}</span>
                    </div>
                    <div v-if="ticket.refund_amount" class="ticket-amount">
                      <span class="text-grey">退款金额</span>
                      <span class="text-error font-weight-bold">￥{{ Number(ticket.refund_amount).toFixed(2) }}</span>
                    </div>
                    <div v-else-if="ticket.request_amount" class="ticket-amount">
                      <span class="text-grey">申请金额</span>
                      <span class="font-weight-medium">￥{{ Number(ticket.request_amount).toFixed(2) }}</span>
                    </div>
                  </div>
                  <div class="ticket-footer">
                    <span class="text-grey text-caption">点击查看详情</span>
                    <v-icon size="small" color="grey">mdi-chevron-right</v-icon>
                  </div>
                </router-link>
              </div>
            </v-card-text>
          </v-card>

          <!-- 分佣记录 -->
          <v-card v-if="order.commission_records && order.commission_records.length > 0" class="mt-4">
            <v-card-title class="d-flex align-center">
              <v-icon class="mr-2" size="small">mdi-account-cash</v-icon>
              分佣记录
              <v-chip size="x-small" class="ml-2">{{ order.commission_records.length }}</v-chip>
            </v-card-title>
            <v-card-text>
              <v-table density="compact">
                <thead>
                  <tr>
                    <th>商品</th>
                    <th>分销商</th>
                    <th>层级</th>
                    <th class="text-right">商品金额</th>
                    <th class="text-right">佣金</th>
                    <th>状态</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="record in order.commission_records" :key="record.id">
                    <td>
                      <div class="font-weight-medium text-truncate" style="max-width: 150px;">{{ record.product_name || '-' }}</div>
                    </td>
                    <td>
                      <div class="font-weight-medium">{{ record.distributor_name || '-' }}</div>
                      <div class="text-caption text-grey">{{ record.distributor_no }}</div>
                    </td>
                    <td>
                      <v-chip size="x-small" :color="getLevelColor(record.level)" variant="tonal">
                        {{ record.level }}级
                      </v-chip>
                    </td>
                    <td class="text-right">¥{{ Number(record.item_amount).toFixed(2) }}</td>
                    <td class="text-right text-success font-weight-medium">¥{{ Number(record.commission_amount).toFixed(2) }}</td>
                    <td>
                      <v-chip 
                        size="x-small" 
                        :color="getCommissionStatusColor(record.status)"
                        variant="tonal"
                      >
                        {{ record.status_text }}
                      </v-chip>
                    </td>
                  </tr>
                </tbody>
              </v-table>
            </v-card-text>
          </v-card>

          <!-- 交易流水 -->
          <v-card v-if="order.payment_transactions && order.payment_transactions.length > 0" class="mt-4">
            <v-card-title class="d-flex align-center">
              <v-icon class="mr-2" size="small">mdi-swap-horizontal</v-icon>
              交易流水
              <v-chip size="x-small" class="ml-2">{{ order.payment_transactions.length }}</v-chip>
            </v-card-title>
            <v-card-text>
              <v-table density="compact">
                <thead>
                  <tr>
                    <th>流水号</th>
                    <th>类型</th>
                    <th>渠道</th>
                    <th class="text-right">金额</th>
                    <th>状态</th>
                    <th>时间</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="tx in order.payment_transactions" :key="tx.id">
                    <td>
                      <div class="font-weight-medium text-caption">{{ tx.transaction_no }}</div>
                    </td>
                    <td>
                      <v-chip 
                        size="x-small" 
                        :color="tx.transaction_type === 'pay' ? 'success' : 'warning'"
                        variant="tonal"
                      >
                        {{ tx.transaction_type_text }}
                      </v-chip>
                    </td>
                    <td>{{ tx.payment_method_text }}</td>
                    <td class="text-right font-weight-medium" :class="tx.transaction_type === 'refund' ? 'text-warning' : 'text-success'">
                      {{ tx.transaction_type === 'refund' ? '-' : '+' }}¥{{ tx.amount.toFixed(2) }}
                    </td>
                    <td>
                      <v-tooltip v-if="tx.status === 'failed' && tx.error_message" :text="tx.error_message" location="top">
                        <template #activator="{ props }">
                          <v-chip 
                            v-bind="props"
                            size="x-small" 
                            :color="getTransactionStatusColor(tx.status)"
                            variant="tonal"
                            style="cursor: pointer"
                          >
                            {{ tx.status_text }}
                          </v-chip>
                        </template>
                      </v-tooltip>
                      <v-chip 
                        v-else
                        size="x-small" 
                        :color="getTransactionStatusColor(tx.status)"
                        variant="tonal"
                      >
                        {{ tx.status_text }}
                      </v-chip>
                    </td>
                    <td class="text-caption text-grey">{{ formatDateTime(tx.created_at) }}</td>
                  </tr>
                </tbody>
              </v-table>
            </v-card-text>
          </v-card>
        </v-col>

        <v-col cols="12" md="4">
          <v-card class="mb-4">
            <v-card-title>订单信息</v-card-title>
            <v-card-text>
              <v-list density="compact">
                <v-list-item>
                  <template #prepend><span class="text-grey">状态</span></template>
                  <template #append>
                    <v-chip :color="statusColor(order.status)" size="small" variant="tonal">
                      {{ order.status_text }}
                    </v-chip>
                  </template>
                </v-list-item>
                <v-list-item>
                  <template #prepend><span class="text-grey">发货类型</span></template>
                  <template #append>
                    <v-chip 
                      v-if="order.shipping_type" 
                      :color="order.shipping_type === 'virtual' ? 'purple' : 'blue'" 
                      size="small" 
                      variant="outlined"
                    >
                      {{ order.shipping_type === 'virtual' ? '虚拟' : '实物' }}
                    </v-chip>
                    <span v-else class="text-grey">-</span>
                  </template>
                </v-list-item>
                <v-divider class="my-2" />
                <v-list-item>
                  <template #prepend><span class="text-grey">商品金额</span></template>
                  <template #append>¥{{ order.product_amount.toFixed(2) }}</template>
                </v-list-item>
                <v-list-item>
                  <template #prepend><span class="text-grey">运费</span></template>
                  <template #append>
                    <v-btn
                      v-if="hasShippingRules"
                      icon="mdi-information-outline"
                      size="x-small"
                      variant="text"
                      class="mr-1"
                      @click="showShippingRuleDialog = true"
                    />
                    <span>¥{{ order.shipping_fee.toFixed(2) }}</span>
                  </template>
                </v-list-item>
                <v-list-item v-if="order.venue_discount_amount > 0">
                  <template #prepend>
                    <div>
                      <span class="text-grey">会场折扣</span>
                      <div v-if="order.venue_discount_snapshot?.discount_description" class="text-caption text-grey">
                        {{ order.venue_discount_snapshot.discount_description }}
                      </div>
                    </div>
                  </template>
                  <template #append>
                    <span class="text-error">-¥{{ order.venue_discount_amount.toFixed(2) }}</span>
                  </template>
                </v-list-item>
                <v-list-item v-if="order.discount_amount > 0">
                  <template #prepend>
                    <div>
                      <span class="text-grey">优惠券</span>
                      <div v-if="order.coupon_snapshot?.name" class="text-caption text-grey">
                        {{ order.coupon_snapshot.name }}
                      </div>
                    </div>
                  </template>
                  <template #append>
                    <span class="text-error">-¥{{ order.discount_amount.toFixed(2) }}</span>
                  </template>
                </v-list-item>
                <v-list-item>
                  <template #prepend><span class="text-grey font-weight-bold">订单总额</span></template>
                  <template #append>
                    <span class="text-primary font-weight-bold text-h6">¥{{ order.total_amount.toFixed(2) }}</span>
                  </template>
                </v-list-item>
              </v-list>
            </v-card-text>
          </v-card>

          <v-card class="mb-4">
            <v-card-title>客户信息</v-card-title>
            <v-card-text>
              <div class="font-weight-medium">{{ order.user.name }}</div>
              <div class="text-grey">{{ order.user.phone }}</div>
            </v-card-text>
          </v-card>

          <v-card v-if="order.admin_user" class="mb-4">
            <v-card-title>代购管理员</v-card-title>
            <v-card-text>
              <div class="font-weight-medium">{{ order.admin_user.name }}</div>
            </v-card-text>
          </v-card>

          <v-card v-if="order.remark" class="mb-4">
            <v-card-title>备注</v-card-title>
            <v-card-text>{{ order.remark }}</v-card-text>
          </v-card>

          <v-card>
            <v-card-title>时间信息</v-card-title>
            <v-card-text>
              <v-list density="compact">
                <v-list-item>
                  <template #prepend><span class="text-grey">创建时间</span></template>
                  <template #append>{{ formatDate(order.created_at) }}</template>
                </v-list-item>
                <v-list-item v-if="order.shipped_at">
                  <template #prepend><span class="text-grey">发货时间</span></template>
                  <template #append>{{ formatDate(order.shipped_at) }}</template>
                </v-list-item>
                <v-list-item v-if="order.completed_at">
                  <template #prepend><span class="text-grey">完成时间</span></template>
                  <template #append>{{ formatDate(order.completed_at) }}</template>
                </v-list-item>
              </v-list>
            </v-card-text>
          </v-card>
        </v-col>
      </v-row>
    </template>

    <!-- 发起售后对话框 -->
    <v-dialog v-model="createTicketDialog" max-width="500">
      <v-card>
        <v-card-title>发起售后</v-card-title>
        <v-card-text>
          <v-select
            v-model="ticketForm.request_type"
            :items="requestTypeOptions"
            label="诉求类型"
            item-title="title"
            item-value="value"
            :rules="[v => !!v || '请选择诉求类型']"
          />
          <v-text-field
            v-model.number="ticketForm.request_amount"
            label="申请金额（可选）"
            type="number"
            prefix="¥"
            :hint="`订单金额: ¥${order?.total_amount?.toFixed(2) || '0.00'}`"
            persistent-hint
          />
          <v-textarea
            v-model="ticketForm.reason"
            label="诉求描述"
            placeholder="请描述售后原因..."
            rows="3"
            class="mt-4"
            :rules="[v => !!v || '请输入诉求描述']"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="createTicketDialog = false">取消</v-btn>
          <v-btn color="primary" :loading="submitting" @click="handleCreateTicket">
            提交
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 完成订单确认对话框 -->
    <v-dialog v-model="completeDialog" max-width="400">
      <v-card>
        <v-card-title>确认完成订单</v-card-title>
        <v-card-text>
          <p>确定要将此订单标记为已完成吗？</p>
          <p class="text-grey text-caption mt-2">完成后订单状态将不可更改</p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="completeDialog = false">取消</v-btn>
          <v-btn color="success" :loading="completing" @click="handleCompleteOrder">
            确认完成
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 物流规则对话框 -->
    <v-dialog v-model="showShippingRuleDialog" max-width="600">
      <v-card>
        <v-card-title>物流规则详情</v-card-title>
        <v-card-text>
          <div v-for="(item, index) in shippingRules" :key="index" class="mb-4">
            <div class="font-weight-medium mb-2">{{ item.productName }}</div>
            <v-sheet rounded class="pa-3 bg-grey-lighten-5">
              <!-- 运费规则 -->
              <div v-if="item.rule.free_shipping_threshold || item.rule.default_shipping_fee" class="mb-2">
                <span class="text-grey">运费规则：</span>
                <template v-if="item.rule.free_shipping_threshold && item.rule.default_shipping_fee">
                  满 {{ item.rule.free_shipping_threshold }} 元包邮，否则 {{ item.rule.default_shipping_fee }} 元运费
                </template>
                <template v-else-if="item.rule.default_shipping_fee">
                  固定运费 {{ item.rule.default_shipping_fee }} 元
                </template>
                <template v-else-if="item.rule.free_shipping_threshold">
                  满 {{ item.rule.free_shipping_threshold }} 元包邮
                </template>
              </div>
              <div v-else class="mb-2">
                <span class="text-grey">运费规则：</span>
                <span>默认包邮</span>
              </div>
              <!-- 不发货地区 -->
              <div v-if="item.rule.restricted_provinces?.length" class="mb-2">
                <span class="text-grey">不发货地区：</span>
                <v-chip
                  v-for="province in item.rule.restricted_provinces"
                  :key="province"
                  size="x-small"
                  color="error"
                  variant="tonal"
                  class="mr-1"
                >
                  {{ province }}
                </v-chip>
              </div>
              <!-- 特定省份运费 -->
              <div v-if="item.rule.non_free_shipping && Object.keys(item.rule.non_free_shipping).length" class="mb-2">
                <span class="text-grey">特定省份运费：</span>
                <v-chip
                  v-for="(fee, province) in item.rule.non_free_shipping"
                  :key="province"
                  size="x-small"
                  variant="tonal"
                  class="mr-1"
                >
                  {{ province }} ¥{{ fee }}
                </v-chip>
              </div>
              <!-- 备注 -->
              <div v-if="item.rule.remark">
                <span class="text-grey">备注：</span>
                <span>{{ item.rule.remark }}</span>
              </div>
            </v-sheet>
          </div>
          <div v-if="shippingRules.length === 0" class="text-grey text-center py-4">
            该订单商品均为全国包邮
          </div>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn @click="showShippingRuleDialog = false">关闭</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 添加包裹对话框 -->
    <AddShipmentDialog
      v-model="addShipmentDialog"
      :order-no="order?.order_no || ''"
      @success="handleShipmentAdded"
    />

    <!-- 删除包裹确认弹窗 -->
    <v-dialog v-model="deleteShipmentDialog" max-width="400">
      <v-card>
        <v-card-title>确认删除</v-card-title>
        <v-card-text>
          确定要删除包裹（{{ shipmentToDelete?.shipping_no }}）吗？删除后无法恢复。
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="deleteShipmentDialog = false">取消</v-btn>
          <v-btn color="error" @click="confirmDeleteShipment">删除</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import ordersApi, { type Order, type OrderShipment } from '@/api/orders'
import { createAfterSaleTicket } from '@/api/afterSaleTickets'
import { useToastStore } from '@/stores/toast'
import { useEnumsStore } from '@/stores/enums'
import Breadcrumb from '@/components/Breadcrumb.vue'
import AddShipmentDialog from './components/AddShipmentDialog.vue'

const route = useRoute()
const router = useRouter()
const toast = useToastStore()
const enumsStore = useEnumsStore()

const breadcrumbs = [
  { title: '控制台', to: { name: 'dashboard' } },
  { title: '订单管理', to: { name: 'orders' } },
  { title: '订单详情', disabled: true }
]

const loading = ref(false)
const order = ref<Order | null>(null)
const createTicketDialog = ref(false)
const completeDialog = ref(false)
const addShipmentDialog = ref(false)
const submitting = ref(false)
const completing = ref(false)
const expandedShipment = ref<number | undefined>(0) // 默认展开第一个包裹
const deleteShipmentDialog = ref(false)
const shipmentToDelete = ref<OrderShipment | null>(null)
const showShippingRuleDialog = ref(false)
const requestTypeOptions = computed(() => enumsStore.ticketRequestTypeOptions)

// 是否有物流规则
const hasShippingRules = computed(() => {
  if (!order.value?.items) return false
  return order.value.items.some(item => item.product_snapshot?.shipping_rule?.enabled)
})

// 物流规则列表（从商品快照中提取）
const shippingRules = computed(() => {
  if (!order.value?.items) return []
  return order.value.items
    .filter(item => item.product_snapshot?.shipping_rule?.enabled)
    .map(item => ({
      productName: item.product_name,
      rule: item.product_snapshot.shipping_rule
    }))
})

const ticketForm = ref({
  request_type: '',
  request_amount: null as number | null,
  reason: ''
})

// 可以发起售后的订单状态：已支付、已发货、已收货、已完成
const canCreateTicket = computed(() => {
  if (!order.value) return false
  return ['paid', 'shipped', 'received', 'completed'].includes(order.value.status)
})

// 可以完成订单的条件：未完成 且 (已收货 或 有已完结的工单)
const canCompleteOrder = computed(() => {
  if (!order.value) return false
  // 已完成或已取消的订单不能再完成
  if (['completed', 'cancelled'].includes(order.value.status)) return false
  if (order.value.status === 'received') return true
  // 检查是否有已完结的工单
  const tickets = order.value.after_sale_tickets || []
  return tickets.some(t => t.status === 'closed')
})

function openCreateTicketDialog() {
  ticketForm.value = {
    request_type: '',
    request_amount: null,
    reason: ''
  }
  createTicketDialog.value = true
}

async function handleCreateTicket() {
  if (!ticketForm.value.request_type || !ticketForm.value.reason) {
    toast.error('请填写完整信息')
    return
  }
  
  submitting.value = true
  try {
    const { data } = await createAfterSaleTicket({
      order_id: order.value!.id,
      request_type: ticketForm.value.request_type,
      reason: ticketForm.value.reason,
      request_amount: ticketForm.value.request_amount || undefined
    })
    toast.success('售后工单已创建')
    createTicketDialog.value = false
    // 跳转到工单详情
    router.push({ name: 'after-sale-ticket-detail', params: { id: data.data.ticket.ticket_no } })
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    submitting.value = false
  }
}

async function handleCompleteOrder() {
  if (!order.value) return
  completing.value = true
  try {
    await ordersApi.complete(order.value.order_no)
    toast.success('订单已完成')
    completeDialog.value = false
    fetchOrder()
  } catch {
    // 错误已由 axios 拦截器统一处理
  } finally {
    completing.value = false
  }
}

const fetchOrder = async () => {
  loading.value = true
  try {
    const { data } = await ordersApi.get(route.params.orderNo as string)
    order.value = data.data.order
    // 如果是已发货/已收货/已完成的实物订单，自动加载物流信息
    if (order.value && order.value.shipping_type === 'physical' &&
        ['shipped', 'received', 'completed'].includes(order.value.status)) {
      fetchLogistics()
    }
  } finally {
    loading.value = false
  }
}

// 物流跟踪
const logistics = reactive({
  loading: false,
  shipments: [] as OrderShipment[],
  shipments_status: ''
})

const fetchLogistics = async () => {
  if (!order.value) return
  logistics.loading = true
  try {
    const { data } = await ordersApi.logistics(order.value.order_no)
    logistics.shipments = data.data.shipments || []
    logistics.shipments_status = data.data.shipments_status || ''
  } catch {
    // 静默失败
  } finally {
    logistics.loading = false
  }
}

// 添加包裹成功后刷新
const handleShipmentAdded = () => {
  fetchLogistics()
  fetchOrder()
}

// 删除包裹
const handleDeleteShipment = (shipment: OrderShipment) => {
  shipmentToDelete.value = shipment
  deleteShipmentDialog.value = true
}

const confirmDeleteShipment = async () => {
  if (!order.value || !shipmentToDelete.value) return
  try {
    await ordersApi.deleteShipment(order.value.order_no, shipmentToDelete.value.id)
    toast.success('包裹已删除')
    deleteShipmentDialog.value = false
    fetchLogistics()
    fetchOrder()
  } catch {
    // 错误已由 API 拦截器统一处理
  }
}

const logisticsStatusColor = (state?: string) => {
  const map: Record<string, string> = {
    '0': 'primary',    // 在途
    '1': 'info',       // 揽收
    '2': 'warning',    // 疑难
    '3': 'success',    // 签收
    '4': 'error',      // 退签
    '5': 'warning',    // 派件
    '6': 'error',      // 退回
    '7': 'purple',     // 转投
    '10': 'info',      // 待清关
    '11': 'info',      // 清关中
    '12': 'success',   // 已清关
    '13': 'error',     // 清关异常
    '14': 'grey',      // 拒签
  }
  return map[state || ''] || 'grey'
}

const statusColor = (status: string) => {
  const map: Record<string, string> = {
    pending_payment: 'warning',
    paid: 'info',
    shipped: 'primary',
    completed: 'success',
    cancelled: 'grey'
  }
  return map[status] || 'grey'
}

const formatDate = (date: string | null) => {
  if (!date) return '-'
  return date.slice(0, 10).replace(/-/g, '/') + ' ' + date.slice(11, 16)
}

const ticketTypeIcon = (type: string) => {
  const map: Record<string, string> = {
    refund_only: 'mdi-cash-refund',
    return_refund: 'mdi-package-variant-closed-remove',
    exchange: 'mdi-swap-horizontal',
    reshipment: 'mdi-truck-delivery',
    other: 'mdi-help-circle'
  }
  return map[type] || 'mdi-headset'
}

// 分佣记录相关
const getLevelColor = (level: number) => {
  const map: Record<number, string> = {
    1: 'primary',
    2: 'info',
    3: 'grey'
  }
  return map[level] || 'grey'
}

const getCommissionStatusColor = (status: string) => {
  const map: Record<string, string> = {
    pending: 'warning',
    settled: 'success',
    cancelled: 'grey'
  }
  return map[status] || 'grey'
}

// 交易流水相关
const getTransactionStatusColor = (status: string) => {
  const map: Record<string, string> = {
    pending: 'warning',
    success: 'success',
    failed: 'error'
  }
  return map[status] || 'grey'
}

const formatDateTime = (date: string | null) => {
  if (!date) return '-'
  return date.slice(5, 10).replace(/-/g, '/') + ' ' + date.slice(11, 16)
}

onMounted(() => {
  fetchOrder()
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
  font-size: 24px;
  font-weight: 500;
  margin: 0;
}

.page-header p {
  color: #666;
  margin: 4px 0 0 0;
}

.gap-2 {
  gap: 8px;
}

.ticket-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.ticket-card {
  display: block;
  text-decoration: none;
  color: inherit;
  border: 1px solid rgba(0, 0, 0, 0.08);
  border-radius: 8px;
  padding: 12px 16px;
  transition: all 0.2s ease;
}

.ticket-card:hover {
  border-color: rgba(var(--v-theme-primary), 0.3);
  background-color: rgba(var(--v-theme-primary), 0.02);
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
}

.ticket-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
}

.ticket-type {
  display: flex;
  align-items: center;
}

.ticket-body {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 8px 0;
  border-top: 1px dashed rgba(0, 0, 0, 0.06);
  border-bottom: 1px dashed rgba(0, 0, 0, 0.06);
}

.ticket-amount,
.ticket-time {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.ticket-amount span:first-child,
.ticket-time span:first-child {
  font-size: 12px;
}

.ticket-footer {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-top: 8px;
}
</style>
