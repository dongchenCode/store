# frozen_string_literal: true

class Category
  include Mongoid::Document
  include Mongoid::Timestamps

  # 字段
  field :name, type: String
  field :path, type: String  # 路径字符串，例如：数码/手机配件/保护壳
  field :level, type: Integer, default: 1
  field :sort_order, type: Integer, default: 0
  field :status, type: String, default: 'active'
  field :icon, type: String
  field :description, type: String

  # 索引
  index({ path: 1 }, { unique: true })
  index({ status: 1 })
  index({ level: 1 })
  index({ sort_order: 1 })

  # 验证
  validates :name, presence: true
  validates :path, presence: true, uniqueness: true

  # 作用域
  scope :active, -> { where(status: 'active') }
  scope :by_level, ->(level) { where(level: level) }
  scope :ordered, -> { order(sort_order: :asc, path: :asc) }

  # 回调
  before_validation :set_level_from_path
  before_create :set_default_sort_order

  # 类方法
  class << self
    # 通过路径前缀查找子分类
    def children_of(path)
      where(path: /^#{Regexp.escape(path)}\/[^\/]+$/)
    end

    # 获取所有顶级分类
    def roots
      by_level(1).ordered
    end

    # 构建树形结构
    def build_tree(categories = nil)
      categories ||= active.ordered.to_a

      # 按层级分组
      by_level = categories.group_by(&:level)
      return [] if by_level.empty?

      # 从顶级开始构建
      roots = by_level[1] || []

      roots.map do |root|
        build_tree_node(root, categories)
      end
    end

    # 构建单个节点及其子节点
    def build_tree_node(category, all_categories)
      children = all_categories.select do |c|
        c.parent_path == category.path
      end

      {
        id: category.id.to_s,
        name: category.name,
        path: category.path,
        level: category.level,
        products_count: category.products_count,
        children: children.map { |child| build_tree_node(child, all_categories) }
      }
    end

    # 通过路径查找或创建分类（自动创建所有父分类）
    def find_or_create_by_path(path_string)
      return nil if path_string.blank?

      parts = path_string.split('/').map(&:strip).reject(&:blank?)
      return nil if parts.empty?

      parts.each_with_index do |name, index|
        current_path = parts[0..index].join('/')
        find_or_create_by(path: current_path) do |category|
          category.name = name
          category.level = index + 1
        end
      end

      find_by(path: parts.join('/'))
    end
  end

  # 实例方法
  def active?
    status == 'active'
  end

  def parent_path
    return nil if level <= 1

    path.split('/')[0..-2].join('/')
  end

  def parent
    return nil if parent_path.blank?

    Category.find_by(path: parent_path)
  end

  def children
    Category.children_of(path).ordered
  end

  def ancestors
    return [] if level <= 1

    paths = []
    current = ''
    path.split('/')[0..-2].each do |part|
      current = current.empty? ? part : "#{current}/#{part}"
      paths << current
    end

    Category.where(:path.in => paths).ordered
  end

  # 获取该分类下的商品数量
  def products_count
    Product.where(category_path: path).count +
      Product.where(category_path: /^#{Regexp.escape(path)}\//).count
  end

  private

  def set_level_from_path
    return unless path.present?

    self.level = path.split('/').length
    self.name = path.split('/').last if name.blank?
  end

  def set_default_sort_order
    return if sort_order.present? && sort_order != 0

    # 获取同级分类的最大排序值
    siblings = level == 1 ? Category.by_level(1) : Category.children_of(parent_path)
    self.sort_order = (siblings.maximum(:sort_order) || 0) + 1
  end
end
