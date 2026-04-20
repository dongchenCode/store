# frozen_string_literal: true

module Api
  class BaseController < ActionController::API
    include ApiErrorHandler

    before_action :set_default_format

    private

    def set_default_format
      request.format = :json unless params[:format]
    end

    protected

    # 当前分页信息
    def pagination_params
      {
        page: params[:page] || 1,
        per_page: [params[:per_page].to_i, 100].min.then { |n| n.positive? ? n : 20 }
      }
    end
  end
end
