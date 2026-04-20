# frozen_string_literal: true

class RequestIdMiddleware
  def initialize(app, options = {})
    @app = app
  end

  def call(env)
    # ActionDispatch::RequestId 中间件已经在前面执行，将 request_id 设置到 env 中
    request_id = env['action_dispatch.request_id'] || env['HTTP_X_REQUEST_ID'] || SecureRandom.uuid

    # 存储到 RequestStore，供后续代码使用
    RequestStore.store[:request_id] = request_id

    status, headers, response = @app.call(env)

    [status, headers, response]
  end
end
