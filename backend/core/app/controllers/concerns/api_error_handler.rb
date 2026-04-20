# API 统一异常处理
module ApiErrorHandler
  extend ActiveSupport::Concern

  included do
    # 捕获所有异常
    rescue_from StandardError, with: :handle_standard_error
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_record_invalid
    rescue_from ActionController::ParameterMissing, with: :handle_parameter_missing
  end

  private

  # 标准错误处理
  def handle_standard_error(exception)
    ExceptionLogger.log(exception, context: {
      controller: self.class.name,
      action: action_name,
      request_id: request.uuid
    })

    render 'api/shared/error', status: :internal_server_error, locals: {
      message: 'Internal server error',
      error: Rails.env.development? ? exception.message : 'An unexpected error occurred'
    }
  end

  # 记录未找到
  def handle_not_found(exception)
    resource_name = (exception.model.to_s.humanize rescue 'Resource')

    render 'api/shared/error', status: :not_found, locals: {
      message: 'Not found',
      error: "#{resource_name} not found"
    }
  end

  # 记录验证失败
  def handle_record_invalid(exception)
    render 'api/shared/error', status: :unprocessable_content, locals: {
      message: 'Validation failed',
      error: 'Validation failed',
      errors: exception.record.errors.full_messages
    }
  end

  # 参数缺失
  def handle_parameter_missing(exception)
    render 'api/shared/error', status: :bad_request, locals: {
      message: 'Parameter missing',
      error: exception.message
    }
  end

  # 通用错误渲染方法
  def render_error(message:, error: nil, errors: nil, status: :unprocessable_content)
    render 'api/shared/error', status: status, locals: {
      message: message,
      error: error,
      errors: errors
    }.compact
  end

  # 通用成功渲染方法
  def render_success(data: nil, message: nil, pagination: nil, status: :ok)
    render 'api/shared/success', status: status, locals: {
      data: data,
      message: message,
      pagination: pagination
    }.compact
  end
end
