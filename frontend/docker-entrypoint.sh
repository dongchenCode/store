#!/bin/sh
set -e

# 打印启动信息
echo "Starting Nginx server..."
echo "Nginx version: $(nginx -v 2>&1)"

# 使用 envsubst 替换 nginx.conf 模板中的环境变量
# 重要：必须指定要替换的变量列表，否则会把 nginx 的 $host 等变量也替换掉
echo "Generating nginx configuration from template..."
envsubst '${ASSIST_HOST} ${CORE_HOST} ${NGINX_ROOT} ${STATIC_CACHE_TIME} ${PROXY_TIMEOUT}' \
    < /etc/nginx/conf.d/default.conf.template \
    > /etc/nginx/conf.d/default.conf

# 生成前端运行时配置文件
echo "Generating frontend config.js from environment variables..."
cat > ${NGINX_ROOT}/config.js <<EOF
// 运行时配置文件
// 此文件在容器启动时由环境变量自动生成
window.APP_CONFIG = {
  // 网易易盾图形验证码配置
  yidun: {
    captchaId: '${YIDUN_CAPTCHA_ID}', // 部署时填入真实的 captcha_id
  },

  // 七牛云存储配置
  qiniu: {
    host: 'https://store-files.deercal.com', // 部署时填入真实的七牛域名
    // 图片处理参数
    imageStyle: {
      thumbnail: '?imageView2/2/w/200/h/200/q/80',     // 缩略图 200x200
      preview: '?imageView2/2/w/400/h/400/q/85',       // 预览图 400x400
      product: '?imageView2/2/w/800/h/800/q/90',       // 商品图 800x800
      original: '',                                     // 原图
    },
  },
  
  // API 基础地址（如果需要的话）
  // apiBaseUrl: '${API_BASE_URL}',
}
EOF

# 检查配置文件是否正确
echo "Testing Nginx configuration..."
nginx -t

# 执行传入的命令或默认启动 nginx
exec "$@"