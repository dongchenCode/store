# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_03_13_091517) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "addresses", force: :cascade do |t|
    t.string "name", null: false
    t.string "phone", null: false
    t.string "province", null: false
    t.string "city", null: false
    t.string "district", null: false
    t.string "address", null: false
    t.string "postal_code"
    t.boolean "is_default", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_no", null: false
    t.index ["user_no"], name: "index_addresses_on_user_no"
  end

  create_table "admin_users", force: :cascade do |t|
    t.string "provider", default: "email", null: false
    t.string "uid", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.boolean "allow_password_change", default: false
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.string "name", null: false
    t.string "email", null: false
    t.string "avatar"
    t.integer "status", default: 1, null: false
    t.json "tokens"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "gearbox_tokens", default: {}
    t.index "((gearbox_tokens ->> 'expires_at'::text))", name: "index_admin_users_on_gearbox_token_expiry"
    t.index ["email"], name: "index_admin_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admin_users_on_reset_password_token", unique: true
    t.index ["status"], name: "index_admin_users_on_status"
    t.index ["uid", "provider"], name: "index_admin_users_on_uid_and_provider", unique: true
  end

  create_table "after_sale_ticket_logs", force: :cascade do |t|
    t.string "operator_type", null: false
    t.bigint "operator_id"
    t.string "action", null: false
    t.text "content"
    t.jsonb "images", default: []
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ticket_no", null: false
    t.index ["operator_type", "operator_id"], name: "index_after_sale_ticket_logs_on_operator_type_and_operator_id"
    t.index ["ticket_no"], name: "index_after_sale_ticket_logs_on_ticket_no"
  end

  create_table "after_sale_ticket_shipments", force: :cascade do |t|
    t.bigint "after_sale_ticket_id", null: false
    t.string "shipping_type", null: false, comment: "物流类型：return-退货 exchange-换货"
    t.string "shipping_company", null: false, comment: "物流公司编码"
    t.string "tracking_number", null: false, comment: "物流单号"
    t.integer "status", default: 0, null: false, comment: "状态：0-运输中 1-已签收 2-异常"
    t.string "status_text", comment: "物流状态文本"
    t.jsonb "tracking_data", default: {}, comment: "物流追踪数据"
    t.boolean "subscribed", default: false, comment: "是否已订阅推送"
    t.string "subscription_salt", comment: "订阅时的签名盐值"
    t.datetime "shipped_at", comment: "发货/寄回时间"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["after_sale_ticket_id", "shipping_type"], name: "idx_ast_shipments_ticket_type", unique: true
    t.index ["after_sale_ticket_id"], name: "index_after_sale_ticket_shipments_on_after_sale_ticket_id"
    t.index ["shipping_company", "tracking_number"], name: "idx_ast_shipments_company_tracking"
  end

  create_table "after_sale_tickets", force: :cascade do |t|
    t.string "ticket_no", null: false
    t.bigint "order_id", null: false
    t.bigint "merchant_id", null: false
    t.string "initiator_type", null: false
    t.bigint "initiator_id"
    t.integer "request_type", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.text "description"
    t.jsonb "images", default: []
    t.integer "resolution_type"
    t.text "resolution_note"
    t.decimal "refund_amount", precision: 10, scale: 2
    t.string "handler_type"
    t.bigint "handler_id"
    t.datetime "handled_at"
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "request_amount", precision: 10, scale: 2
    t.string "user_no", null: false
    t.datetime "returned_at"
    t.datetime "exchange_shipped_at"
    t.index ["handler_type", "handler_id"], name: "index_after_sale_tickets_on_handler_type_and_handler_id"
    t.index ["initiator_type", "initiator_id"], name: "index_after_sale_tickets_on_initiator_type_and_initiator_id"
    t.index ["merchant_id"], name: "index_after_sale_tickets_on_merchant_id"
    t.index ["order_id"], name: "index_after_sale_tickets_on_order_id"
    t.index ["request_type"], name: "index_after_sale_tickets_on_request_type"
    t.index ["status"], name: "index_after_sale_tickets_on_status"
    t.index ["ticket_no"], name: "index_after_sale_tickets_on_ticket_no", unique: true
    t.index ["user_no"], name: "index_after_sale_tickets_on_user_no"
  end

  create_table "banners", force: :cascade do |t|
    t.bigint "merchant_id", null: false
    t.string "title", null: false, comment: "轮播图标题"
    t.string "image_url", null: false, comment: "图片地址"
    t.string "link_url", comment: "跳转地址（小程序页面路径或外部链接）"
    t.string "platform", default: "all", null: false, comment: "展示平台: all, h5, miniprogram"
    t.integer "sort_order", default: 0, null: false, comment: "排序"
    t.integer "status", default: 0, null: false, comment: "状态: 0-未启用, 1-已启用"
    t.datetime "start_at", comment: "开始时间"
    t.datetime "end_at", comment: "结束时间"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["merchant_id", "platform", "status"], name: "index_banners_on_merchant_id_and_platform_and_status"
    t.index ["merchant_id", "sort_order"], name: "index_banners_on_merchant_id_and_sort_order"
    t.index ["merchant_id"], name: "index_banners_on_merchant_id"
  end

  create_table "cart_items", force: :cascade do |t|
    t.string "user_no", null: false, comment: "用户编号"
    t.string "venue_no", comment: "来源会场编号"
    t.string "product_id", null: false, comment: "商品ID"
    t.string "sku_id", null: false, comment: "SKU ID"
    t.integer "quantity", default: 1, null: false, comment: "数量"
    t.string "merchant_code", null: false, comment: "商户代码"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source", default: "cart", null: false, comment: "来源：cart=购物车, buy_now=立即购买"
    t.index ["merchant_code"], name: "index_cart_items_on_merchant_code"
    t.index ["user_no", "product_id", "sku_id", "source"], name: "idx_cart_items_unique", unique: true
    t.index ["user_no"], name: "index_cart_items_on_user_no"
  end

  create_table "commission_records", force: :cascade do |t|
    t.integer "level", null: false, comment: "分销层级（1或2）"
    t.string "rule_type", null: false, comment: "规则来源类型（Product/Venue）"
    t.decimal "commission_amount", precision: 10, scale: 2, null: false, comment: "实际佣金金额"
    t.string "status", default: "pending", null: false, comment: "状态（pending/settled/cancelled）"
    t.datetime "settled_at", comment: "结算时间"
    t.jsonb "snapshot", default: {}, comment: "规则快照"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "distributor_no", null: false
    t.string "order_item_no", null: false, comment: "订单商品编号"
    t.decimal "item_amount", precision: 10, scale: 2, default: "0.0", null: false, comment: "订单商品金额（扣除优惠后）"
    t.string "order_no", null: false, comment: "订单编号"
    t.index ["distributor_no"], name: "index_commission_records_on_distributor_no"
    t.index ["order_item_no"], name: "index_commission_records_on_order_item_no"
    t.index ["order_no"], name: "index_commission_records_on_order_no"
    t.index ["status"], name: "index_commission_records_on_status"
  end

  create_table "coupons", force: :cascade do |t|
    t.bigint "merchant_id", null: false
    t.string "name", null: false, comment: "优惠券名称"
    t.text "description", comment: "优惠券描述"
    t.string "coupon_no", null: false, comment: "优惠券编号"
    t.integer "coupon_type", default: 0, null: false, comment: "类型: 0-满减券, 1-折扣券, 2-立减券, 3-运费券"
    t.decimal "discount_amount", precision: 10, scale: 2, comment: "优惠金额（满减券、立减券、运费券）"
    t.decimal "discount_rate", precision: 5, scale: 2, comment: "折扣率（折扣券，如 8.5 表示 8.5折）"
    t.decimal "min_amount", precision: 10, scale: 2, comment: "最低消费金额（使用门槛）"
    t.decimal "max_discount", precision: 10, scale: 2, comment: "最高优惠金额（折扣券专用）"
    t.integer "scope_type", default: 0, null: false, comment: "范围类型: 0-全场, 1-指定品类, 2-指定商品"
    t.jsonb "scope_data", default: {}, comment: "范围数据（品类路径、商品ID等）"
    t.integer "total_quantity", comment: "总发放数量（null 表示不限量）"
    t.integer "received_quantity", default: 0, null: false, comment: "已领取数量"
    t.integer "used_quantity", default: 0, null: false, comment: "已使用数量"
    t.integer "per_user_limit", default: 1, comment: "每人限领数量（null 表示不限）"
    t.integer "validity_type", default: 0, null: false, comment: "有效期类型: 0-固定时间段, 1-领取后N天"
    t.datetime "valid_from", comment: "有效期开始（固定时间段）"
    t.datetime "valid_until", comment: "有效期结束（固定时间段）"
    t.integer "valid_days", comment: "领取后有效天数（相对时间）"
    t.integer "status", default: 0, null: false, comment: "状态: 0-草稿, 1-进行中, 2-已暂停, 3-已结束"
    t.boolean "stackable", default: false, null: false, comment: "是否可叠加使用"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "scene", default: 0, null: false, comment: "场景: 0-通用领取, 1-新用户注册, 2-活动赠送, 3-定向发放"
    t.index ["coupon_no"], name: "index_coupons_on_coupon_no", unique: true
    t.index ["coupon_type"], name: "index_coupons_on_coupon_type"
    t.index ["merchant_id", "status"], name: "index_coupons_on_merchant_id_and_status"
    t.index ["merchant_id"], name: "index_coupons_on_merchant_id"
    t.index ["scene"], name: "index_coupons_on_scene"
    t.index ["valid_until"], name: "index_coupons_on_valid_until"
  end

  create_table "customer_service_links", force: :cascade do |t|
    t.bigint "merchant_id", null: false
    t.string "name", null: false
    t.string "url", null: false
    t.integer "status", default: 1, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["merchant_id", "position"], name: "index_customer_service_links_on_merchant_id_and_position"
    t.index ["merchant_id", "status"], name: "index_customer_service_links_on_merchant_id_and_status"
    t.index ["merchant_id"], name: "index_customer_service_links_on_merchant_id"
  end

  create_table "distribution_rules", force: :cascade do |t|
    t.string "target_type", null: false, comment: "规则目标类型（Product/Venue）"
    t.string "target_id", null: false, comment: "规则目标ID（商品ID/会场ID）"
    t.boolean "enabled", default: true, null: false, comment: "是否启用"
    t.datetime "start_at", comment: "开始时间"
    t.datetime "end_at", comment: "结束时间"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "commission_type", default: "percent", comment: "佣金类型（fixed: 固定金额, percent: 百分比）"
    t.decimal "commission_value", precision: 10, scale: 2, default: "0.0", comment: "佣金数值"
    t.index ["enabled"], name: "index_distribution_rules_on_enabled"
    t.index ["target_type", "target_id"], name: "index_distribution_rules_on_target_type_and_target_id"
  end

  create_table "distribution_settings", force: :cascade do |t|
    t.string "key", null: false, comment: "设置键"
    t.string "value", comment: "设置值"
    t.text "description", comment: "设置描述"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_distribution_settings_on_key", unique: true
  end

  create_table "express_companies", force: :cascade do |t|
    t.string "name", null: false, comment: "快递公司名称"
    t.string "code", null: false, comment: "快递100编码"
    t.string "company_type", comment: "公司类型：国内运输商/国际运输商/国际邮政"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_express_companies_on_code", unique: true
    t.index ["company_type"], name: "index_express_companies_on_company_type"
    t.index ["name"], name: "index_express_companies_on_name"
  end

  create_table "merchant_customers", force: :cascade do |t|
    t.bigint "merchant_id", null: false
    t.integer "orders_count", default: 0, null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "last_order_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_no", null: false
    t.index ["merchant_id", "user_no"], name: "idx_merchant_customers_merchant_user_no", unique: true
    t.index ["merchant_id"], name: "index_merchant_customers_on_merchant_id"
    t.index ["user_no"], name: "index_merchant_customers_on_user_no"
  end

  create_table "merchant_user_merchants", force: :cascade do |t|
    t.bigint "merchant_user_id", null: false
    t.bigint "merchant_id", null: false
    t.boolean "is_primary", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["merchant_id"], name: "index_merchant_user_merchants_on_merchant_id"
    t.index ["merchant_user_id", "merchant_id"], name: "idx_merchant_user_merchants_unique", unique: true
    t.index ["merchant_user_id"], name: "index_merchant_user_merchants_on_merchant_user_id"
  end

  create_table "merchant_users", force: :cascade do |t|
    t.string "provider", default: "email", null: false
    t.string "uid", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.boolean "allow_password_change", default: false
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.string "name", null: false
    t.string "email", null: false
    t.string "phone"
    t.string "avatar"
    t.integer "status", default: 1, null: false
    t.json "tokens"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "trusted", default: false, null: false
    t.index ["email"], name: "index_merchant_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_merchant_users_on_reset_password_token", unique: true
    t.index ["status"], name: "index_merchant_users_on_status"
    t.index ["uid", "provider"], name: "index_merchant_users_on_uid_and_provider", unique: true
  end

  create_table "merchants", force: :cascade do |t|
    t.string "name", null: false
    t.string "code", null: false
    t.integer "status", default: 1, null: false
    t.string "contact_name"
    t.string "contact_phone"
    t.string "contact_email"
    t.text "address"
    t.text "description"
    t.string "logo"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "custom_fields", default: [], null: false
    t.string "secret_key", comment: "嵌入接口密钥（用于第三方嵌入签名验证）"
    t.string "h5_base_url", comment: "H5 基础URL（可选，不填则使用默认）"
    t.string "lm_payment_host", comment: "禄鸣支付服务地址"
    t.index ["code"], name: "index_merchants_on_code", unique: true
    t.index ["status"], name: "index_merchants_on_status"
  end

  create_table "order_items", force: :cascade do |t|
    t.string "product_id", null: false, comment: "商品ID（MongoDB ObjectId）"
    t.jsonb "product_snapshot", default: {}, null: false, comment: "商品快照（含SKU信息）"
    t.integer "quantity", default: 1, null: false, comment: "购买数量"
    t.decimal "unit_price", precision: 10, scale: 2, default: "0.0", null: false, comment: "单价（促销后）"
    t.decimal "total_price", precision: 10, scale: 2, default: "0.0", null: false, comment: "小计（= 单价 × 数量，促销后）"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "order_no", null: false, comment: "订单编号"
    t.string "order_item_no", null: false, comment: "订单商品编号"
    t.string "venue_no", comment: "会场编号"
    t.decimal "original_price", precision: 10, scale: 2, default: "0.0", null: false, comment: "商品总原价（= SKU单价 × 数量，不含促销优惠）"
    t.decimal "promotion_discount", precision: 10, scale: 2, default: "0.0", null: false, comment: "促销优惠金额"
    t.decimal "venue_discount", precision: 10, scale: 2, default: "0.0", null: false, comment: "会场折扣金额"
    t.decimal "coupon_discount", precision: 10, scale: 2, default: "0.0", null: false, comment: "优惠券折扣金额"
    t.decimal "final_price", precision: 10, scale: 2, default: "0.0", null: false, comment: "实付金额（扣除所有优惠后）"
    t.jsonb "venue_discount_snapshot", default: {}, comment: "会场折扣规则快照"
    t.index ["order_item_no"], name: "index_order_items_on_order_item_no", unique: true
    t.index ["order_no"], name: "index_order_items_on_order_no"
    t.index ["product_id"], name: "index_order_items_on_product_id"
  end

  create_table "order_shipments", force: :cascade do |t|
    t.string "order_no", null: false, comment: "订单号"
    t.string "shipping_company", null: false, comment: "物流公司编码"
    t.string "shipping_no", null: false, comment: "物流单号"
    t.integer "status", default: 0, null: false, comment: "状态：0-运输中 1-已签收 2-异常"
    t.string "status_text", comment: "物流状态文本"
    t.jsonb "tracking_data", default: {}, comment: "物流追踪数据"
    t.boolean "subscribed", default: false, comment: "是否已订阅推送"
    t.string "subscription_salt", comment: "订阅时的签名盐值"
    t.text "remark", comment: "备注（如：包裹1、包裹2）"
    t.datetime "shipped_at", comment: "发货时间"
    t.datetime "signed_at", comment: "签收时间"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_no"], name: "index_order_shipments_on_order_no"
    t.index ["shipping_company", "shipping_no"], name: "idx_shipments_company_no", unique: true
    t.index ["status"], name: "index_order_shipments_on_status"
  end

  create_table "orders", force: :cascade do |t|
    t.string "order_no", null: false, comment: "订单编号（唯一业务标识）"
    t.bigint "merchant_id", null: false, comment: "商户ID"
    t.integer "status", default: 0, null: false, comment: "订单状态（0-待支付, 1-已支付, 2-已发货, 3-已完成, 4-已取消, 5-已退款）"
    t.integer "shipping_type", comment: "配送方式"
    t.decimal "total_amount", precision: 10, scale: 2, default: "0.0", null: false, comment: "订单总金额（实付）"
    t.decimal "product_amount", precision: 10, scale: 2, default: "0.0", null: false, comment: "商品总金额（优惠后）"
    t.decimal "shipping_fee", precision: 10, scale: 2, default: "0.0", null: false, comment: "运费"
    t.jsonb "shipping_address", default: {}, comment: "收货地址快照"
    t.bigint "admin_user_id", comment: "后台操作员ID"
    t.datetime "shipped_at", comment: "发货时间"
    t.datetime "completed_at", comment: "完成时间"
    t.text "remark", comment: "订单备注"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "received_at", comment: "签收时间"
    t.datetime "cancelled_at", comment: "取消时间"
    t.bigint "user_coupon_id", comment: "用户优惠券ID"
    t.decimal "discount_amount", precision: 10, scale: 2, default: "0.0", null: false, comment: "优惠券抵扣金额"
    t.jsonb "coupon_snapshot", default: {}, comment: "优惠券快照"
    t.decimal "venue_discount_amount", precision: 10, scale: 2, default: "0.0", null: false, comment: "会场折扣总金额"
    t.decimal "total_commission", precision: 10, scale: 2, default: "0.0", comment: "订单总佣金"
    t.string "user_no", null: false, comment: "用户编号"
    t.string "distributor_path", comment: "分销路径快照（下单时用户的分销关系链）"
    t.datetime "paid_at"
    t.string "payment_method"
    t.index ["admin_user_id"], name: "index_orders_on_admin_user_id"
    t.index ["distributor_path"], name: "index_orders_on_distributor_path"
    t.index ["merchant_id", "status"], name: "index_orders_on_merchant_id_and_status"
    t.index ["merchant_id"], name: "index_orders_on_merchant_id"
    t.index ["order_no"], name: "index_orders_on_order_no", unique: true
    t.index ["status"], name: "index_orders_on_status"
    t.index ["user_coupon_id"], name: "index_orders_on_user_coupon_id"
    t.index ["user_no"], name: "index_orders_on_user_no"
  end

  create_table "payment_transactions", force: :cascade do |t|
    t.string "order_no", null: false, comment: "订单号"
    t.string "transaction_no", null: false, comment: "交易流水号"
    t.integer "transaction_type", default: 0, null: false, comment: "交易类型: 0=支付 1=退款"
    t.integer "payment_method", default: 0, null: false, comment: "支付方式: 0=禄鸣 1=微信"
    t.integer "amount_cents", null: false, comment: "交易金额(分)"
    t.integer "status", default: 0, null: false, comment: "状态: 0=待处理 1=成功 2=失败"
    t.string "request_id", null: false, comment: "请求ID，用于日志追踪"
    t.string "channel_transaction_no", comment: "渠道返回的交易号"
    t.string "error_message", comment: "错误信息"
    t.string "remark", comment: "备注"
    t.string "operator_type"
    t.bigint "operator_id", comment: "操作人"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_payment_transactions_on_created_at"
    t.index ["operator_type", "operator_id"], name: "index_payment_transactions_on_operator"
    t.index ["order_no"], name: "index_payment_transactions_on_order_no"
    t.index ["payment_method"], name: "index_payment_transactions_on_payment_method"
    t.index ["request_id"], name: "index_payment_transactions_on_request_id"
    t.index ["status"], name: "index_payment_transactions_on_status"
    t.index ["transaction_no"], name: "index_payment_transactions_on_transaction_no", unique: true
    t.index ["transaction_type"], name: "index_payment_transactions_on_transaction_type"
  end

  create_table "user_coupons", force: :cascade do |t|
    t.bigint "coupon_id", null: false
    t.bigint "order_id"
    t.string "coupon_no", null: false, comment: "优惠券编号（冗余，方便查询）"
    t.string "user_coupon_no", null: false, comment: "用户优惠券唯一编号"
    t.datetime "valid_from", null: false, comment: "有效期开始"
    t.datetime "valid_until", null: false, comment: "有效期结束"
    t.datetime "used_at", comment: "使用时间"
    t.datetime "locked_at", comment: "锁定时间（下单时锁定）"
    t.jsonb "coupon_snapshot", default: {}, null: false, comment: "优惠券数据快照"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_no", null: false
    t.index ["coupon_id"], name: "index_user_coupons_on_coupon_id"
    t.index ["order_id"], name: "index_user_coupons_on_order_id"
    t.index ["user_coupon_no"], name: "index_user_coupons_on_user_coupon_no", unique: true
    t.index ["user_no", "coupon_no"], name: "index_user_coupons_on_user_no_and_coupon_no"
    t.index ["user_no", "order_id"], name: "index_user_coupons_on_user_no_and_order_id"
    t.index ["user_no"], name: "index_user_coupons_on_user_no"
    t.index ["valid_until"], name: "index_user_coupons_on_valid_until"
  end

  create_table "users", force: :cascade do |t|
    t.string "provider", default: "email", null: false
    t.string "uid", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.boolean "allow_password_change", default: false
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.string "name"
    t.string "nickname"
    t.string "image"
    t.string "email"
    t.string "phone"
    t.integer "status", default: 1, null: false
    t.json "tokens"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "is_distributor", default: false, null: false, comment: "是否是分销商"
    t.datetime "distributor_activated_at", comment: "成为分销商的时间"
    t.decimal "total_commission_earned", precision: 10, scale: 2, default: "0.0", null: false, comment: "累计佣金收益"
    t.decimal "available_commission", precision: 10, scale: 2, default: "0.0", null: false, comment: "可提现佣金"
    t.string "invitation_code"
    t.string "user_no", null: false
    t.string "distributor_path", comment: "分销路径（斜杠分隔的上级用户no）"
    t.string "wechat_openid", comment: "微信小程序 openid"
    t.string "wechat_unionid", comment: "微信 unionid"
    t.index ["distributor_path"], name: "index_users_on_distributor_path"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["invitation_code"], name: "index_users_on_invitation_code", unique: true
    t.index ["is_distributor"], name: "index_users_on_is_distributor"
    t.index ["phone"], name: "index_users_on_phone"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["status"], name: "index_users_on_status"
    t.index ["uid", "provider"], name: "index_users_on_uid_and_provider", unique: true
    t.index ["user_no"], name: "index_users_on_user_no", unique: true
    t.index ["wechat_openid"], name: "index_users_on_wechat_openid", unique: true, where: "(wechat_openid IS NOT NULL)"
    t.index ["wechat_unionid"], name: "index_users_on_wechat_unionid", where: "(wechat_unionid IS NOT NULL)"
  end

  create_table "venue_products", force: :cascade do |t|
    t.string "product_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "venue_no", null: false
    t.index ["product_id"], name: "index_venue_products_on_product_id"
    t.index ["venue_no", "product_id"], name: "index_venue_products_on_venue_no_and_product_id", unique: true
  end

  create_table "venues", force: :cascade do |t|
    t.string "name", null: false
    t.string "title", null: false
    t.text "description"
    t.jsonb "tags", default: []
    t.string "section", null: false
    t.integer "status", default: 0, null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "venue_no"
    t.string "cover_images", default: [], array: true
    t.bigint "merchant_id"
    t.string "discount_type"
    t.decimal "discount_threshold", precision: 10, scale: 2
    t.decimal "discount_value", precision: 10, scale: 2
    t.boolean "discount_enabled", default: false, null: false
    t.datetime "discount_start_at"
    t.datetime "discount_end_at"
    t.string "distribution_rule_priority", default: "product", comment: "分销规则优先级（product: 商品优先, venue: 会场优先）"
    t.index ["discount_enabled"], name: "index_venues_on_discount_enabled"
    t.index ["discount_type"], name: "index_venues_on_discount_type"
    t.index ["merchant_id", "section"], name: "index_venues_on_merchant_id_and_section"
    t.index ["merchant_id"], name: "index_venues_on_merchant_id"
    t.index ["section"], name: "index_venues_on_section"
    t.index ["sort_order"], name: "index_venues_on_sort_order"
    t.index ["status"], name: "index_venues_on_status"
    t.index ["venue_no"], name: "index_venues_on_venue_no", unique: true
  end

  add_foreign_key "after_sale_ticket_shipments", "after_sale_tickets"
  add_foreign_key "after_sale_tickets", "merchants"
  add_foreign_key "after_sale_tickets", "orders"
  add_foreign_key "banners", "merchants"
  add_foreign_key "coupons", "merchants"
  add_foreign_key "customer_service_links", "merchants"
  add_foreign_key "merchant_customers", "merchants"
  add_foreign_key "merchant_user_merchants", "merchant_users"
  add_foreign_key "merchant_user_merchants", "merchants"
  add_foreign_key "orders", "admin_users"
  add_foreign_key "orders", "merchants"
  add_foreign_key "orders", "user_coupons"
  add_foreign_key "user_coupons", "coupons"
  add_foreign_key "user_coupons", "orders"
  add_foreign_key "venues", "merchants"
end
