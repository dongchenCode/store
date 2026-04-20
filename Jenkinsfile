// Jenkinsfile
// CI/CD Pipeline for Gearbox Application
// 
// Attention:
// - 必须安装 SSH Pipeline Steps 插件以支持 SSH 操作。
// - 必须安装 Config File Provider 插件以支持配置文件管理。
// - 这是为【多分支】流水线设计的 Jenkinsfile。

def utils
def envConfig

pipeline {
    agent any
    
    environment {
        IMAGE_TAG = "${env.BUILD_NUMBER}-${env.GIT_COMMIT.take(7)}"
    }
    
    stages {
        stage('Initialize') {
            steps {
                script {
                    utils = load 'jenkins/utils.groovy'

                    env.CURRENT_BRANCH = env.BRANCH_NAME

                    envConfig = utils.loadEnvConfig(env.CURRENT_BRANCH)

                    echo ""
                    echo "🔧 Loaded configuration for branch: ${env.CURRENT_BRANCH}"
                    echo "    - Commit Hash: ${env.GIT_COMMIT}"
                    echo "    - Image Tag: ${env.IMAGE_TAG}"
                    echo ""
                }
            }
        }
        
        stage('Build') {
            when {
                expression { envConfig.build.enabled }
            }
            steps {
                script {
                    echo "🐳 Building Docker images..."

                    env.DOCKER_REGISTRY = envConfig.docker_registry
                    env.CORE_IMAGE_NAME = envConfig.build.core_repository
                    env.FRONTEND_IMAGE_NAME = envConfig.build.frontend_repository
                    
                    sh "docker compose -f docker-compose.ci.yml build core-builder frontend-builder"
                }
            }
        }

        stage('Push to Registry') {
            when {
                expression { envConfig.build.enabled }
            }
            steps {
                script {
                    echo "📦 Pushing images to registry..."
                    docker.withRegistry("https://${envConfig.docker_registry}", envConfig.credentials.harbor) {
                        sh "docker push ${envConfig.docker_registry}/${envConfig.build.core_repository}:${env.IMAGE_TAG}"
                        sh "docker push ${envConfig.docker_registry}/${envConfig.build.frontend_repository}:${env.IMAGE_TAG}"
                    }
                }
            }
        }

        stage('Deploy') {
            when {
                expression { envConfig.deploy.enabled }
            }
            steps {
                script {
                    echo "🚀 Deploying application..."
                    envConfig.deploy.server_list.each { server ->
                        def deployConfig = [
                            ssh_credential: envConfig.credentials.ssh,
                            registry: envConfig.docker_registry,
                            core_repository: envConfig.build.core_repository,
                            frontend_repository: envConfig.build.frontend_repository,
                            image_tag: server.image_tag ?: env.IMAGE_TAG,
                            server: server.server,
                            user: server.user,
                            path: server.path,
                            compose_file: server.compose_file,
                            env_file_id: server.env_file_id,
                            core_host_port: server.core_host_port,
                            admin_host_port: server.admin_host_port,
                            merchant_host_port: server.merchant_host_port,
                            h5_lm_host_port: server.h5_lm_host_port,
                            container_suffix: server.container_suffix ?: ""
                        ]
                        utils.deployToServer(deployConfig)
                    }
                }
            }
        }
    }

    post {
        success {
            script {
                echo "✅ Pipeline completed successfully!"
            }
        }

        failure {
            script {
                echo "❌ Pipeline failed!"
            }
        }

        always {
            script {
                echo "🧹 Cleaning up..."
                sh """
                    # 停止并删除容器（保留 trivy-cache 卷）
                    docker compose -f docker-compose.ci.yml down || true
                    
                    # 清理构建的镜像
                    docker rmi ${envConfig.docker_registry}/${envConfig.build.core_repository}:${env.IMAGE_TAG} || true
                    docker rmi ${envConfig.docker_registry}/${envConfig.build.frontend_repository}:${env.IMAGE_TAG} || true
                """
            }
        }
    }
}