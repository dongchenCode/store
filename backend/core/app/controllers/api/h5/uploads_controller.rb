# frozen_string_literal: true

module Api
  module H5
    class UploadsController < BaseController
      # POST /api/h5/uploads/token
      # 获取七牛上传凭证（前端直传）
      def token
        expires = (params[:expires] || 3600).to_i
        @upload_prefix = params[:prefix] || "h5/#{current_merchant.code}/#{current_user.user_no}"

        service = QiniuService.new
        @upload_token = service.generate_upload_token(
          expires: expires,
          mime_limit: 'image/*',
          fsize_limit: 10.megabytes
        )

        @upload_host = Settings.qiniu.host
        @upload_region = 'z0' # 华东区域
      end
    end
  end
end
