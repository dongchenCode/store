module Api
  module Merchant
    class DistributorsController < BaseController
      # GET /api/merchant/distributors
      # 获取分销商列表
      def index
        keyword = params[:keyword]

        @distributors = User.where(is_distributor: true).order(distributor_activated_at: :desc)

        if keyword.present?
          @distributors = @distributors.where(
            'name LIKE ? OR email LIKE ? OR phone LIKE ?',
            "%#{keyword}%", "%#{keyword}%", "%#{keyword}%"
          )
        end

        @distributors = @distributors.page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/merchant/distributors/index'
      end

      # GET /api/merchant/distributors/:id
      # 获取分销商详情
      def show
        @distributor = User.find_by!(user_no: params[:id])

        unless @distributor.is_distributor?
          return render_error(message: '该用户不是分销商', status: :not_found)
        end

        @stats = @distributor.distribution_stats

        render 'api/merchant/distributors/show'
      end

      # GET /api/merchant/distributors/:id/commissions
      # 获取分销商的佣金记录
      def commissions
        @distributor = User.find_by!(user_no: params[:id])

        unless @distributor.is_distributor?
          return render_error(message: '该用户不是分销商', status: :not_found)
        end

        status = params[:status]

        @records = @distributor.commission_records.includes(:order).order(created_at: :desc)
        @records = @records.where(status: status) if status.present?
        @records = @records.page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/merchant/distributors/commissions'
      end

      # GET /api/merchant/distributors/:id/sub_distributors
      # 获取分销商的直属下级列表
      def sub_distributors
        @distributor = User.find_by!(user_no: params[:id])

        unless @distributor.is_distributor?
          return render_error(message: '该用户不是分销商', status: :not_found)
        end

        @sub_distributors = @distributor.sub_distributors
                                        .order(distributor_activated_at: :desc)
                                        .page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/merchant/distributors/sub_distributors'
      end

      private

      # 统计某分销商下的所有下级人数（所有层级）
      def count_all_descendants(distributor)
        return 0 unless distributor.is_distributor?
        User.where("distributor_path LIKE ?", "#{distributor.distributor_path}/%").count
      end
    end
  end
end
