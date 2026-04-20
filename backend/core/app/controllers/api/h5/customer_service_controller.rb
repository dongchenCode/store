# frozen_string_literal: true

module Api
  module H5
    class CustomerServiceController < BaseController
      skip_before_action :authenticate_api_h5_user!

      # GET /api/h5/customer_service/random
      # 随机获取一个活跃的客服链接
      def random
        @link = current_merchant.customer_service_links.random_active

        if @link
          render :random
        else
          render_error(message: '暂无客服', status: :not_found)
        end
      end
    end
  end
end
