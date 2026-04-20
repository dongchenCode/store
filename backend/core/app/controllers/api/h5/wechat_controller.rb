# frozen_string_literal: true

module Api
  module H5
    class WechatController < BaseController
      skip_before_action :authenticate_api_h5_user!, only: [:js_config]

      # GET /api/h5/wechat/js_config
      # 获取微信 JS SDK 配置
      #
      # 请求参数：
      # - url: 当前页面 URL（不含 hash 部分）
      #
      # 返回：
      # - app_id: 公众号 AppID
      # - timestamp: 时间戳
      # - nonce_str: 随机字符串
      # - signature: 签名
      def js_config
        url = params[:url]

        if url.blank?
          return render_error(message: '缺少 url 参数', status: :bad_request)
        end

        begin
          # 请求头会携带 X-App-Key，作为公众号标识
          config = WechatJsSdkService.get_js_config(url, app_key: app_key)
          render_success(data: config)
        rescue WechatJsSdkService::Error => e
          render_error(message: e.message, status: :internal_server_error)
        end
      end
    end
  end
end
