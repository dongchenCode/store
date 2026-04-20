# frozen_string_literal: true

# 异常日志记录工具类
# 提供统一的异常日志格式，便于日志分析
class ExceptionLogger
  # 记录异常日志（单行 JSON 格式）
  #
  # @param exception [Exception] 异常对象
  # @param context [Hash] 额外的上下文信息
  # @param backtrace_lines [Integer] 堆栈行数，默认 10
  # @param level [Symbol] 日志级别，默认 :error
  #
  # @example
  #   ExceptionLogger.log(e, context: { user_id: 123, action: 'create' })
  #   ExceptionLogger.log(e, context: { method: 'forward_request' }, backtrace_lines: 5)
  def self.log(exception, context: {}, backtrace_lines: 10, level: :error)
    log_data = {
      error: exception.class.name,
      message: exception.message,
      backtrace: exception.backtrace&.first(backtrace_lines)
    }.merge(context)

    Qywx.error("ExceptionLogger: #{exception.class} - #{exception.message}")

    Rails.logger.public_send(level, log_data.to_json)
  end

  # 记录简单错误消息（单行 JSON 格式）
  #
  # @param message [String] 错误消息
  # @param context [Hash] 额外的上下文信息
  # @param level [Symbol] 日志级别，默认 :error
  #
  # @example
  #   ExceptionLogger.log_message('Failed to process request', context: { request_id: '123' })
  def self.log_message(message, context: {}, level: :error)
    log_data = {
      error: message
    }.merge(context)

    Rails.logger.public_send(level, log_data.to_json)
  end
end
