# frozen_string_literal: true

module Api
  module Merchant
    class ExpressCompaniesController < BaseController
      # GET /api/merchant/express_companies
      # 获取快递公司列表（支持搜索）
      def index
        @companies = ExpressCompany.search(params[:keyword]).sorted

        # 类型筛选
        @companies = @companies.where(company_type: params[:company_type]) if params[:company_type].present?

        if params[:page].present?
          @companies = @companies.page(pagination_params[:page]).per(pagination_params[:per_page])
          render_success(
            data: { express_companies: @companies.map { |c| company_json(c) } },
            pagination: ApiResponse.pagination_meta(@companies)
          )
        else
          render_success(data: { express_companies: @companies.map { |c| company_json(c) } })
        end
      end

      # POST /api/merchant/express_companies/detect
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

      private

      def company_json(company)
        {
          id: company.id,
          name: company.name,
          code: company.code,
          company_type: company.company_type
        }
      end
    end
  end
end
