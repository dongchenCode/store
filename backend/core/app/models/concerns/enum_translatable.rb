# frozen_string_literal: true

# 枚举翻译支持
# 使用 Rails I18n 管理枚举值的翻译
#
# 使用示例：
#   Order.human_status(:paid)          # => "已支付"
#   order.human_status                  # => "已支付"（当前实例的状态）
#   Order.status_options                # => [["待支付", "pending_payment"], ["已支付", "paid"], ...]
#   Order.status_options_for_select     # => [{ text: "待支付", value: "pending_payment" }, ...]
#
module EnumTranslatable
  extend ActiveSupport::Concern

  class_methods do
    # 翻译枚举值
    # @param enum_name [Symbol] 枚举名称，如 :status
    # @param value [String, Symbol] 枚举值，如 :paid
    # @return [String] 翻译后的文本
    def human_enum_value(enum_name, value)
      return '' if value.blank?

      I18n.t(
        value,
        scope: [:enums, model_name.i18n_key, enum_name],
        default: value.to_s.humanize
      )
    end

    # 为指定枚举生成类方法
    # 例如: Order.human_status(:paid) => "已支付"
    def define_human_enum_method(enum_name)
      define_singleton_method("human_#{enum_name}") do |value|
        human_enum_value(enum_name, value)
      end

      # 生成选项数组，用于表单下拉选择
      # 例如: Order.status_options => [["待支付", "pending_payment"], ["已支付", "paid"]]
      define_singleton_method("#{enum_name}_options") do
        public_send(enum_name.to_s.pluralize).keys.map do |key|
          [human_enum_value(enum_name, key), key]
        end
      end

      # 生成选项数组（Hash 格式），便于前端使用
      # 例如: Order.status_options_for_select => [{ text: "待支付", value: "pending_payment" }]
      define_singleton_method("#{enum_name}_options_for_select") do
        public_send(enum_name.to_s.pluralize).keys.map do |key|
          { text: human_enum_value(enum_name, key), value: key }
        end
      end
    end
  end

  # 实例方法：翻译当前实例的枚举值
  # 例如: order.human_status => "已支付"
  def human_enum_value(enum_name)
    value = public_send(enum_name)
    self.class.human_enum_value(enum_name, value)
  end

  private

  # 在枚举定义后自动注册翻译方法
  # 需要在 model 中调用 translates_enum :status 来启用
  def self.included(base)
    base.extend ClassMethods
  end

  module ClassMethods
    # 声明需要翻译的枚举
    # @param enum_names [Array<Symbol>] 枚举名称列表
    #
    # 使用示例：
    #   class Order < ApplicationRecord
    #     include EnumTranslatable
    #     enum :status, { pending: 0, paid: 1 }
    #     translates_enum :status
    #   end
    #
    def translates_enum(*enum_names)
      enum_names.each do |enum_name|
        define_human_enum_method(enum_name)

        # 定义实例方法
        define_method("human_#{enum_name}") do
          human_enum_value(enum_name)
        end
      end
    end
  end
end
