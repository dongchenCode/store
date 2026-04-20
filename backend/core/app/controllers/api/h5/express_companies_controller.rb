# frozen_string_literal: true

module Api
  module H5
    class ExpressCompaniesController < BaseController
      # POST /api/h5/express_companies/detect
      # 根据快递单号智能识别快递公司
      def detect
        tracking_no = params[:tracking_no]

        if tracking_no.blank?
          return render_error(message: '请输入快递单号', status: :bad_request)
        end

        result = Kuaidi100Service.auto_detect_company(tracking_no: tracking_no)

        if result[:success]
          render_success(data: { companies: result[:companies] })
        else
          render_success(data: { companies: [] }, message: result[:message])
        end
      end
    end
  end
end
