# frozen_string_literal: true

class ExpressCompany < ApplicationRecord
  validates :name, presence: true
  validates :code, presence: true, uniqueness: true

  scope :domestic, -> { where(company_type: '国内运输商') }
  scope :international, -> { where(company_type: '国际运输商') }
  scope :postal, -> { where(company_type: '国际邮政') }

  # 搜索快递公司（支持名称和编码模糊搜索）
  scope :search, ->(keyword) {
    return all if keyword.blank?
    where('name ILIKE :keyword OR code ILIKE :keyword', keyword: "%#{keyword}%")
  }

  # 按名称首字母排序，国内运输商优先
  scope :sorted, -> {
    order(
      Arel.sql("CASE company_type WHEN '国内运输商' THEN 0 WHEN '国际运输商' THEN 1 ELSE 2 END"),
      :name
    )
  }

  # 从 Excel 导入快递公司数据
  def self.import_from_xlsx(file_path)
    require 'roo'

    xlsx = Roo::Spreadsheet.open(file_path)
    sheet = xlsx.sheet(0)

    imported = 0
    skipped = 0

    # 数据从第3行开始（第1行是标题，第2行是表头）
    (3..sheet.last_row).each do |i|
      row = sheet.row(i)
      name = row[0].to_s.strip
      code = row[1].to_s.strip
      company_type = row[2].to_s.strip

      next if name.blank? || code.blank?

      record = find_or_initialize_by(code: code)
      record.name = name
      record.company_type = company_type

      if record.save
        imported += 1
      else
        skipped += 1
        Rails.logger.warn "[ExpressCompany] 导入跳过: #{name} (#{code}): #{record.errors.full_messages.join(', ')}"
      end
    end

    Rails.logger.info "[ExpressCompany] 导入完成: 导入 #{imported} 条, 跳过 #{skipped} 条"
    { imported: imported, skipped: skipped }
  end
end
