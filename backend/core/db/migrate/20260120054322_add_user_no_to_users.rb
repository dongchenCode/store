class AddUserNoToUsers < ActiveRecord::Migration[7.1]
  def up
    add_column :users, :user_no, :string

    # 为现有用户生成 user_no
    User.reset_column_information
    User.find_each do |user|
      user.update_column(:user_no, BSON::ObjectId.new.to_s)
    end

    # 添加非空约束和唯一索引
    change_column_null :users, :user_no, false
    add_index :users, :user_no, unique: true
  end

  def down
    remove_index :users, :user_no
    remove_column :users, :user_no
  end
end
