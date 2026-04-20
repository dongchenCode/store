class ChangeAfterSaleTicketLogsToUseTicketNo < ActiveRecord::Migration[7.1]
  def change
    # 添加 ticket_no 字段
    add_column :after_sale_ticket_logs, :ticket_no, :string, null: true

    # 迁移数据：将现有记录的 after_sale_ticket_id 转换为 ticket_no
    reversible do |dir|
      dir.up do
        execute <<-SQL
          UPDATE after_sale_ticket_logs
          SET ticket_no = after_sale_tickets.ticket_no
          FROM after_sale_tickets
          WHERE after_sale_ticket_logs.after_sale_ticket_id = after_sale_tickets.id
        SQL
      end
    end

    # 设置 ticket_no 为非空
    change_column_null :after_sale_ticket_logs, :ticket_no, false

    # 添加索引
    add_index :after_sale_ticket_logs, :ticket_no

    # 移除外键约束和原来的 after_sale_ticket_id 字段
    remove_foreign_key :after_sale_ticket_logs, :after_sale_tickets
    remove_column :after_sale_ticket_logs, :after_sale_ticket_id, :bigint
  end
end
