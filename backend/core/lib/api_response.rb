# API Response Service - 提供辅助方法，实际渲染使用 jbuilder
class ApiResponse
  # 获取当前请求 ID
  def self.request_id
    RequestStore.store[:request_id] || "unknown"
  end

  # 获取当前时间戳
  def self.timestamp
    Time.now
  end

  # 标准分页信息
  def self.pagination_meta(collection)
    {
      current_page: collection.current_page,
      per_page: collection.limit_value,
      total_pages: collection.total_pages,
      total_count: collection.total_count
    }
  end
end
