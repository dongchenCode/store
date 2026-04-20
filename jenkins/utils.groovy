// jenkins/utils.groovy

// 配置读取函数
def loadEnvConfig(String branch) {
    def config = readYaml file: 'jenkins/config.yml'
    return config[branch] ?: error("No configuration found for branch: ${branch}")
}

// 部署函数
def deployToServer(Map config) {
    echo "🚀 Deploying to server: ${config.server}"

    def remote = [:]
    remote.name = config.server
    remote.host = config.server
    remote.user = config.user
    remote.allowAnyHosts = true

    withCredentials([sshUserPrivateKey(credentialsId: config.ssh_credential, keyFileVariable: 'SSH_KEY')]) {
        remote.identityFile = SSH_KEY

        // 检查并创建部署目录
        sshCommand remote: remote, command: """
            set -e
            if [ ! -d "${config.path}" ]; then
                echo "📁 Creating deployment directory: ${config.path}"
                mkdir -p ${config.path}
            fi
        """

        // 上传环境变量配置文件
        configFileProvider([configFile(fileId: config.env_file_id, targetLocation: '.env')]) {
            echo "📤 Uploading environment configuration..."
            // 向 .env 追加部署相关的变量
            sh """
                echo "" >> .env
                echo "# Docker 镜像配置" >> .env
                echo "DOCKER_REGISTRY=${config.registry}" >> .env
                echo "CORE_IMAGE_NAME=${config.core_repository}" >> .env
                echo "FRONTEND_IMAGE_NAME=${config.frontend_repository}" >> .env
                echo "IMAGE_TAG=${config.image_tag}" >> .env
                echo "CORE_HOST_PORT=${config.core_host_port}" >> .env
                echo "ADMIN_HOST_PORT=${config.admin_host_port}" >> .env
                echo "MERCHANT_HOST_PORT=${config.merchant_host_port}" >> .env
                echo "H5_LM_HOST_PORT=${config.h5_lm_host_port}" >> .env
                echo "CONTAINER_SUFFIX=${config.container_suffix}" >> .env
            """
            sshPut remote: remote, from: '.env', into: "${config.path}/.env"
        }
        
        // 上传 docker-compose 文件
        echo "📤 Uploading docker-compose file..."

        def target_compose = "docker-compose.yml"

        sshPut remote: remote, from: config.compose_file, into: "${config.path}/${target_compose}"

        sshCommand remote: remote, command: """
            set -e
            cd ${config.path}

            # 拉取最新镜像并重启服务
            # docker-compose 会自动读取 .env 中的环境变量
            docker compose -f ${target_compose} pull
            docker compose -f ${target_compose} up -d --remove-orphans
            
            # 清理旧镜像
            docker image prune -f
            
            echo "✅ Deployment completed"
        """
    }
}

// 健康检查函数
def healthCheck(String url, int retries = 3, int delay = 10) {
    if (!url) {
        echo "⚠️  No health check URL configured, skipping..."
        return true
    }
    
    echo "💚 Running health check on ${url}..."
    
    for (int i = 1; i <= retries; i++) {
        sleep delay
        
        def response = sh(
            script: "curl -f -s ${url} || echo 'FAILED'",
            returnStdout: true
        ).trim()
        
        if (!response.contains('FAILED')) {
            echo "✅ Health check passed on attempt ${i}"
            return true
        }
        
        if (i < retries) {
            echo "⚠️  Health check failed, retrying (${i}/${retries})..."
        }
    }
    
    error("❌ Health check failed after ${retries} attempts!")
}

return this