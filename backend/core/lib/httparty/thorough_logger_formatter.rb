# frozen_string_literal: true

module HTTParty
  # 自定义 HTTParty Logger Formatter
  # 以 JSON 格式记录请求和响应的详细信息，方便日志系统检索
  class ThoroughLoggerFormatter
    def initialize(logger, level)
      @logger = logger
      @level = level
    end

    def format(request, response)
      start_time = Time.now

      log_data = {
        request_id: RequestStore.store[:request_id],
        http_method: request.http_method.to_s.upcase,
        url: request.path.to_s,
        request_headers: filtered_headers(request.options[:headers]),
        response_code: response.code,
        response_message: response.message,
        response_headers: filtered_headers(response.headers),
        timestamp: start_time.iso8601,
        level: response.code >= 400 ? 'ERROR' : 'INFO',
        message: "HTTParty: #{request.http_method.to_s.upcase} #{request.path}"
      }

      # 可选：添加请求体（仅当存在时）
      if request.options[:body]
        log_data[:request_body] = truncate_body(request.options[:body])
      end

      # 可选：添加查询参数
      if request.options[:query]
        log_data[:request_query] = request.options[:query]
      end

      # 添加响应体（截断处理）
      log_data[:response_body] = truncate_body(response.body)

      # 过滤掉空值
      log_data.compact!

      @logger.send(@level, log_data.to_json)
    end

    private

    def filtered_headers(headers)
      return {} if headers.nil? || headers.empty?

      filtered = {}
      headers.each do |key, value|
        key_str = key.to_s
        unless sensitive_header?(key_str)
          filtered[key_str] = value
        else
          filtered[key_str] = '[FILTERED]'
        end
      end
      filtered
    end

    def sensitive_header?(name)
      sensitive_patterns = [
        /authorization/i,
        /cookie/i,
        /token/i,
        /secret/i,
        /password/i,
        /api[_-]?key/i
      ]

      sensitive_patterns.any? { |pattern| name.match?(pattern) }
    end

    def truncate_body(body, max_length = 1000)
      return nil if body.nil?

      body_str = body.is_a?(String) ? body : body.to_s
      return nil if body_str.empty?

      # 确保是 UTF-8 编码的字符串
      body_str = body_str.force_encoding('UTF-8')

      # 如果包含无效的 UTF-8 序列，尝试清理
      unless body_str.valid_encoding?
        body_str = body_str.encode('UTF-8', invalid: :replace, undef: :replace, replace: '?')
      end

      # 尝试解析为 JSON 以便格式化
      begin
        parsed = JSON.parse(body_str)
        json_str = parsed.to_json
        # 按字符数截断，而不是字节数
        json_str.length > max_length ? "#{json_str[0, max_length]}... [truncated]" : parsed
      rescue JSON::ParserError
        # 不是 JSON，直接截断（按字符数）
        body_str.length > max_length ? "#{body_str[0, max_length]}... [truncated]" : body_str
      end
    end
  end
end
