#!/bin/bash
set -e

# 如果传入了自定义命令，执行自定义命令
if [ $# -gt 0 ]; then
    exec "$@"
fi

# 运行数据库迁移
echo "Running database migrations..."
bundle exec rake db:prepare
echo "Database migrations completed."

# 清理旧的 server.pid
if [ -f tmp/pids/server.pid ]; then
    echo "Removing old server.pid..."
    rm -f tmp/pids/server.pid
fi


# 启动 Rails 服务器
echo "Starting Rails server..."
bundle exec rails server -e production -p 3000 -b 0.0.0.0