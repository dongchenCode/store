# frozen_string_literal: true

class OrderExportService
  # 预定义可导出的字段
  EXPORT_FIELDS = {
    # 订单基本信息
    'order_no' => { label: '订单号', group: '订单信息' },
    'status' => { label: '订单状态', group: '订单信息' },
    'created_at' => { label: '下单时间', group: '订单信息' },
    'remark' => { label: '订单备注', group: '订单信息' },

    # 金额信息
    'total_amount' => { label: '订单总额', group: '金额信息' },
    'product_amount' => { label: '商品金额', group: '金额信息' },
    'shipping_fee' => { label: '运费', group: '金额信息' },

    # 客户信息
    'customer_name' => { label: '客户姓名', group: '客户信息' },
    'customer_phone' => { label: '客户电话', group: '客户信息' },

    # 收货地址
    'shipping_receiver' => { label: '收货人', group: '收货地址' },
    'shipping_phone' => { label: '收货电话', group: '收货地址' },
    'shipping_province' => { label: '省份', group: '收货地址' },
    'shipping_city' => { label: '城市', group: '收货地址' },
    'shipping_district' => { label: '区县', group: '收货地址' },
    'shipping_address' => { label: '详细地址', group: '收货地址' },
    'shipping_full_address' => { label: '完整地址', group: '收货地址' },

    # 发货信息
    'shipping_type' => { label: '发货类型', group: '发货信息' },
    'shipping_company' => { label: '物流公司', group: '发货信息' },
    'shipping_no' => { label: '物流单号', group: '发货信息' },
    'shipped_at' => { label: '发货时间', group: '发货信息' },
    'completed_at' => { label: '完成时间', group: '发货信息' },
    'shipping_remark' => { label: '发货备注', group: '发货信息' },

    # 商品信息（会生成多行）
    'product_name' => { label: '商品名称', group: '商品信息' },
    'product_specs' => { label: '商品规格', group: '商品信息' },
    'product_quantity' => { label: '数量', group: '商品信息' },
    'product_unit_price' => { label: '单价', group: '商品信息' },
    'product_total_price' => { label: '小计', group: '商品信息' }
  }.freeze

  # 状态映射
  STATUS_LABELS = {
    'pending_payment' => '待支付',
    'paid' => '已支付',
    'shipped' => '已发货',
    'completed' => '已完成',
    'cancelled' => '已取消'
  }.freeze

  SHIPPING_TYPE_LABELS = {
    'physical' => '实物发货',
    'virtual' => '虚拟发货',
    nil => '-'
  }.freeze

  attr_reader :orders, :fields, :group_by_fields, :custom_field_definitions

  def initialize(orders:, fields:, group_by_fields: [], custom_field_definitions: [])
    @orders = orders
    @fields = fields  # 用户选择的字段（按顺序）
    @group_by_fields = group_by_fields  # 归类字段
    @custom_field_definitions = custom_field_definitions  # 商户自定义字段定义
  end

  # 获取可用的导出字段列表
  def self.available_fields(custom_field_definitions = [])
    fields = EXPORT_FIELDS.map do |key, info|
      { key: key, label: info[:label], group: info[:group] }
    end

    # 添加商品自定义字段
    custom_field_definitions.each do |field|
      fields << {
        key: "custom_#{field['name']}",
        label: field['name'],
        group: '商品扩展信息'
      }
    end

    fields
  end

  # 获取可用于归类排序的字段（排除商品信息组，因为一个订单可能有多个商品）
  def self.groupable_fields(custom_field_definitions = [])
    # 不可用于归类的字段组
    excluded_groups = ['商品信息']

    fields = EXPORT_FIELDS.reject { |_key, info| excluded_groups.include?(info[:group]) }
                          .map { |key, info| { key: key, label: info[:label], group: info[:group] } }

    # 添加商品扩展信息字段（可用于归类）
    custom_field_definitions.each do |field|
      fields << {
        key: "custom_#{field['name']}",
        label: field['name'],
        group: '商品扩展信息'
      }
    end

    fields
  end

  # 生成 Excel 数据
  def generate_xlsx
    package = Axlsx::Package.new
    workbook = package.workbook

    workbook.add_worksheet(name: '订单数据') do |sheet|
      # 样式
      header_style = sheet.styles.add_style(
        bg_color: '4472C4',
        fg_color: 'FFFFFF',
        b: true,
        alignment: { horizontal: :center, vertical: :center }
      )

      # 表头
      sheet.add_row(build_headers, style: header_style)

      # 先生成所有数据行，再按归类字段排序
      all_rows = build_all_rows
      sorted_rows = sort_rows_by_group(all_rows)

      sorted_rows.each do |row_data|
        sheet.add_row(row_data[:values])
      end
    end

    package.to_stream.read
  end

  private

  # 构建所有数据行（包含排序用的原始值）
  def build_all_rows
    rows = []
    orders.each do |order|
      items = order.order_items.to_a

      if items.empty? || !has_product_fields?
        rows << build_row_with_sort_keys(order, nil)
      else
        items.each do |item|
          rows << build_row_with_sort_keys(order, item)
        end
      end
    end
    rows
  end

  # 构建单行数据（包含排序用的原始值）
  def build_row_with_sort_keys(order, item)
    values = fields.map { |field_key| get_field_value(order, item, field_key) }
    sort_keys = group_by_fields.map { |field_key| get_field_value(order, item, field_key) }

    { values: values, sort_keys: sort_keys }
  end

  # 按归类字段对行排序
  def sort_rows_by_group(rows)
    return rows if group_by_fields.blank?

    rows.sort_by do |row|
      row[:sort_keys].map { |v| v.to_s }
    end
  end

  def build_headers
    fields.map do |field_key|
      if field_key.start_with?('custom_')
        field_key.sub('custom_', '')
      else
        EXPORT_FIELDS[field_key]&.dig(:label) || field_key
      end
    end
  end

  def has_product_fields?
    product_field_keys = %w[product_name product_specs product_quantity product_unit_price product_total_price]
    (fields & product_field_keys).any? || fields.any? { |f| f.start_with?('custom_') }
  end

  def get_field_value(order, item, field_key)
    case field_key
    # 订单基本信息
    when 'order_no' then order.order_no
    when 'status' then STATUS_LABELS[order.status] || order.status
    when 'created_at' then format_datetime(order.created_at)
    when 'remark' then order.remark

    # 金额信息
    when 'total_amount' then order.total_amount.to_f
    when 'product_amount' then order.product_amount.to_f
    when 'shipping_fee' then order.shipping_fee.to_f

    # 客户信息
    when 'customer_name' then order.user&.name
    when 'customer_phone' then order.user&.phone

    # 收货地址
    when 'shipping_receiver' then order.shipping_address&.dig('name')
    when 'shipping_phone' then order.shipping_address&.dig('phone')
    when 'shipping_province' then order.shipping_address&.dig('province')
    when 'shipping_city' then order.shipping_address&.dig('city')
    when 'shipping_district' then order.shipping_address&.dig('district')
    when 'shipping_address' then order.shipping_address&.dig('address')
    when 'shipping_full_address' then order.shipping_address&.dig('full_address')

    # 发货信息
    when 'shipping_type' then SHIPPING_TYPE_LABELS[order.shipping_type]
    when 'shipping_company' then order.order_shipments.first&.shipping_company_name
    when 'shipping_no' then order.order_shipments.first&.shipping_no
    when 'shipped_at' then format_datetime(order.shipped_at)
    when 'completed_at' then format_datetime(order.completed_at)
    when 'shipping_remark' then order.order_shipments.first&.remark

    # 商品信息
    when 'product_name' then item&.product_name
    when 'product_specs' then format_specs(item&.sku_specs)
    when 'product_quantity' then item&.quantity
    when 'product_unit_price' then item&.unit_price&.to_f
    when 'product_total_price' then item&.total_price&.to_f

    # 自定义字段
    else
      if field_key.start_with?('custom_')
        custom_field_name = field_key.sub('custom_', '')
        get_custom_field_value(item, custom_field_name)
      end
    end
  end

  def get_custom_field_value(item, field_name)
    return nil unless item

    snapshot = item.product_snapshot
    return nil unless snapshot

    custom_values = snapshot['custom_field_values'] || snapshot[:custom_field_values] || {}
    custom_values[field_name]
  end

  def format_datetime(time)
    return nil unless time
    time.in_time_zone('Beijing').strftime('%Y-%m-%d %H:%M:%S')
  end

  def format_specs(specs)
    return nil unless specs.is_a?(Hash)
    specs.map { |k, v| "#{k}: #{v}" }.join(', ')
  end
end
