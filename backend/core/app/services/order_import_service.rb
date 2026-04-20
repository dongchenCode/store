# frozen_string_literal: true

require 'roo'

class OrderImportService
  # 发货类型映射
  SHIPPING_TYPE_MAP = {
    '实物发货' => 'physical',
    '物流发货' => 'physical',
    'physical' => 'physical',
    '虚拟发货' => 'virtual',
    'virtual' => 'virtual'
  }.freeze

  # 需要识别的列名
  COLUMN_MAPPINGS = {
    order_no: %w[订单号 order_no orderno],
    shipping_type: %w[发货类型 shipping_type shippingtype],
    shipping_company: %w[物流公司 shipping_company shippingcompany 快递公司],
    shipping_no: %w[物流单号 shipping_no shippingno 快递单号 运单号],
    remark: %w[备注 remark 包裹备注]
  }.freeze

  attr_reader :file, :merchant, :results

  def initialize(file:, merchant:)
    @file = file
    @merchant = merchant
    @results = {
      total: 0,
      success: 0,
      failed: 0,
      errors: []
    }
  end

  def import!
    spreadsheet = parse_file
    return if spreadsheet.nil?

    header = spreadsheet.row(1).map { |h| h.to_s.strip.downcase }
    column_indices = detect_columns(header)

    # 验证必需列
    unless column_indices[:order_no]
      @results[:errors] << { row: 0, message: '未找到订单号列，请确保表头包含"订单号"或"order_no"' }
      return @results
    end

    unless column_indices[:shipping_type]
      @results[:errors] << { row: 0, message: '未找到发货类型列，请确保表头包含"发货类型"或"shipping_type"' }
      return @results
    end

    # 按订单号分组收集行数据，同一订单的多行合并处理
    order_rows = {}
    (2..spreadsheet.last_row).each do |row_num|
      row = spreadsheet.row(row_num)
      order_no = row[column_indices[:order_no]]&.to_s&.strip
      next if order_no.blank?

      order_rows[order_no] ||= []
      order_rows[order_no] << { row_num: row_num, row: row }
    end

    # 按订单逐个处理
    order_rows.each do |order_no, rows|
      @results[:total] += 1
      process_order_rows(order_no, rows, column_indices)
    end

    @results
  end

  private

  def parse_file
    extension = File.extname(file.original_filename).downcase
    case extension
    when '.xlsx'
      Roo::Excelx.new(file.path)
    when '.xls'
      Roo::Excel.new(file.path)
    when '.csv'
      Roo::CSV.new(file.path)
    else
      @results[:errors] << { row: 0, message: "不支持的文件格式: #{extension}，请上传 xlsx、xls 或 csv 文件" }
      nil
    end
  rescue RuntimeError => e
    @results[:errors] << { row: 0, message: "文件解析失败: #{e.message}" }
    nil
  end

  def detect_columns(header)
    indices = {}

    COLUMN_MAPPINGS.each do |key, possible_names|
      header.each_with_index do |col, index|
        if possible_names.any? { |name| col.include?(name.downcase) }
          indices[key] = index
          break
        end
      end
    end

    indices
  end

  def process_order_rows(order_no, rows, column_indices)
    first_row_num = rows.first[:row_num]

    # 查找订单
    order = Order.where(merchant_id: @merchant.id, order_no: order_no).first
    unless order
      add_error(first_row_num, "订单不存在: #{order_no}")
      return
    end

    # 检查订单状态
    unless order.can_ship?
      add_error(first_row_num, "订单 #{order_no} 状态不允许发货（当前状态: #{order.status}）")
      return
    end

    # 收集该订单的所有发货信息，按快递单号去重
    shipments_to_create = {}
    shipping_type = nil

    rows.each do |entry|
      row = entry[:row]
      row_num = entry[:row_num]

      shipping_type_raw = row[column_indices[:shipping_type]]&.to_s&.strip
      parsed_type = SHIPPING_TYPE_MAP[shipping_type_raw]
      unless parsed_type
        add_error(row_num, "无效的发货类型: #{shipping_type_raw}，请使用'实物发货'或'虚拟发货'")
        return
      end

      # 同一订单的发货类型应一致，以第一行为准
      shipping_type ||= parsed_type

      if parsed_type == 'physical'
        shipping_company = column_indices[:shipping_company] ? row[column_indices[:shipping_company]]&.to_s&.strip : nil
        shipping_no = column_indices[:shipping_no] ? row[column_indices[:shipping_no]]&.to_s&.strip : nil
        remark = column_indices[:remark] ? row[column_indices[:remark]]&.to_s&.strip : nil

        if shipping_company.blank?
          add_error(row_num, "订单 #{order_no} 为实物发货，必须填写物流公司")
          return
        end
        if shipping_no.blank?
          add_error(row_num, "订单 #{order_no} 为实物发货，必须填写物流单号")
          return
        end

        # 同一快递单号只记录一次（去重）
        unless shipments_to_create.key?(shipping_no)
          shipments_to_create[shipping_no] = {
            shipping_company: shipping_company,
            shipping_no: shipping_no,
            remark: remark
          }
        end
      end
    end

    # 执行发货
    begin
      ActiveRecord::Base.transaction do
        order.update!(shipping_type: shipping_type)

        if shipping_type == 'physical'
          shipments_to_create.each_value do |shipment_info|
            order.ship!(
              shipping_company: shipment_info[:shipping_company],
              shipping_no: shipment_info[:shipping_no],
              remark: shipment_info[:remark]
            )
          end
        else
          order.virtual_ship!
        end
      end
      @results[:success] += 1
    rescue RuntimeError => e
      add_error(first_row_num, "订单 #{order_no} 发货失败: #{e.message}")
    end
  end

  def add_error(row_num, message)
    @results[:failed] += 1
    @results[:errors] << { row: row_num, message: message }
  end
end
