# 构建阶段
FROM node:20-alpine AS builder

# 启用 corepack 以支持 yarn 4
RUN corepack enable

WORKDIR /workspace

# 配置 yarn 镜像源
RUN yarn config set npmRegistryServer https://registry.npmmirror.com

# 复制 workspace 配置和 lock 文件
COPY package.json yarn.lock ./

# 复制前端项目的 package.json
COPY admin/package.json ./admin/
COPY merchant/package.json ./merchant/
COPY h5-lm/package.json ./h5-lm/

# 安装依赖
RUN yarn install --immutable

# 复制前端源代码
COPY admin ./admin
COPY merchant ./merchant
COPY h5-lm ./h5-lm

# 构建前端项目
RUN yarn workspace admin build
RUN yarn workspace merchant build
RUN yarn workspace h5-lm build

# 生产阶段
FROM nginx:1.27-alpine

# 安装 curl 用于健康检查
RUN apk add --no-cache curl

# 复制启动脚本
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

# 复制自定义 nginx 配置模板
COPY nginx.conf.template /etc/nginx/conf.d/default.conf.template

# 复制构建好的静态文件到 nginx 目录
COPY --from=builder /workspace/admin/dist /usr/share/nginx/html/spa/admin
COPY --from=builder /workspace/merchant/dist /usr/share/nginx/html/spa/merchant
COPY --from=builder /workspace/h5-lm/dist /usr/share/nginx/html/spa/h5-lm

# 暴露端口
EXPOSE 80

# 健康检查
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost/health || exit 1

# 设置启动脚本
ENTRYPOINT ["/docker-entrypoint.sh"]

# 启动 nginx
CMD ["nginx", "-g", "daemon off;"]
