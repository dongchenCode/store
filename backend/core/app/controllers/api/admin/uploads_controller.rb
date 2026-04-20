# frozen_string_literal: true

module Api
  module Admin
    class UploadsController < BaseController
      # POST /api/admin/uploads/token
      # 获取七牛上传凭证（前端直传）
      def token
        expires = (params[:expires] || 3600).to_i
        @upload_prefix = params[:prefix] || 'admin'

        service = QiniuService.new
        # 不指定 key，让前端上传时动态生成
        @upload_token = service.generate_upload_token(
          expires: expires,
          mime_limit: 'image/*',
          fsize_limit: 2.megabytes
        )

        @upload_host = Settings.qiniu.host
        @upload_region = 'z0' # 华东区域
      end
    end
  end
end
