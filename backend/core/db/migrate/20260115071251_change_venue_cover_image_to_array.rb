class ChangeVenueCoverImageToArray < ActiveRecord::Migration[7.1]
  def up
    # 添加新的数组字段
    add_column :venues, :cover_images, :string, array: true, default: []

    # 迁移现有数据
    execute <<-SQL
      UPDATE venues
      SET cover_images = ARRAY[cover_image]
      WHERE cover_image IS NOT NULL AND cover_image != ''
    SQL

    # 删除旧字段
    remove_column :venues, :cover_image
  end

  def down
    add_column :venues, :cover_image, :string

    execute <<-SQL
      UPDATE venues
      SET cover_image = cover_images[1]
      WHERE array_length(cover_images, 1) > 0
    SQL

    remove_column :venues, :cover_images
  end
end
