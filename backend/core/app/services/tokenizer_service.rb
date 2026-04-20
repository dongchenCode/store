# frozen_string_literal: true

# 分词服务 - 用于中文搜索优化
# 调用外部 jieba 分词服务，将文本分解为词语数组
#
# 使用示例:
#   TokenizerService.tokenize("苹果手机壳透明款")
#   # => ["苹果", "手机", "手机壳", "透明", "透明款"]
#
class TokenizerService
  include HTTParty
  base_uri Settings.gearbox.host
  headers 'X-App-Id' => Settings.gearbox.app_id

  # 默认超时时间（秒）
  DEFAULT_TIMEOUT = 3

  class << self
    # 对文本进行分词
    # @param text [String] 要分词的文本
    # @param mode [String] 分词模式: 'search' (搜索模式，细粒度) 或 'default' (精确模式)
    # @return [Array<String>] 分词结果数组
    def tokenize(text, mode: 'search')
      return [] if text.blank?

      # 清理文本
      clean_text = text.to_s.strip
      return [] if clean_text.empty?

      response = post('/api/public/text/tokenize',
                      body: { text: clean_text, mode: mode }.to_json,
                      headers: { 'Content-Type' => 'application/json' },
                      timeout: DEFAULT_TIMEOUT)

      if response.success?
        tokens = response.parsed_response['data']['tokens'] || []
        # 过滤空白和单字符（可选）
        tokens.select { |t| t.present? }
      else
        Rails.logger.warn "[TokenizerService] Request failed: #{response.code} - #{response.message}"
        fallback_tokenize(clean_text)
      end
    rescue RuntimeError => e
      Rails.logger.error "[TokenizerService] Error: #{e.message}"
      fallback_tokenize(text)
    end

    # 检查服务是否可用
    def available?
      response = get('/health', timeout: 1)
      response.success?
    rescue RuntimeError
      false
    end

    private

    # 降级方案：简单按空格和标点分割
    # 当分词服务不可用时使用
    def fallback_tokenize(text)
      return [] if text.blank?

      # 简单分割：按空格、标点符号分割
      text.to_s
          .gsub(/[[:punct:]]/, ' ')  # 标点替换为空格
          .split(/\s+/)               # 按空格分割
          .map(&:strip)
          .reject { |t| t.empty? || t.length < 2 }
          .uniq
    end
  end
end
