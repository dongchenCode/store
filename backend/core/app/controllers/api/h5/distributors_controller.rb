module Api
  module H5
    class DistributorsController < BaseController
      before_action :authenticate_api_h5_user!, except: [:show_invitation]
      before_action :set_user_by_token_if_present, only: [:show_invitation]

      # GET /api/h5/distributors/invitation/:code
      # 查看邀请信息
      def show_invitation
        @invitation_code = params[:code]
        @distributor = User.find_distributor_by_invitation_code(@invitation_code)

        unless @distributor
          return render_error(message: '邀请码无效或已过期', status: :not_found)
        end

        @max_level = DistributionSetting.max_distributor_level
        @distributor_level = @distributor.distributor_level
        @can_invite = @distributor_level < @max_level

        render 'api/h5/distributors/show_invitation'
      end

      # POST /api/h5/distributors/apply
      # 申请成为分销商
      def apply
        parent_code = params[:invitation_code]

        if current_user.is_distributor?
          return render_error(message: '您已经是分销商了')
        end

        parent_id = nil
        if parent_code.present?
          parent = User.find_distributor_by_invitation_code(parent_code)
          if parent.nil?
            return render_error(message: '邀请码无效')
          end

          # 检查层级限制
          max_level = DistributionSetting.max_distributor_level
          if parent.distributor_level >= max_level
            return render_error(message: "邀请人已达最大分销层级(#{max_level}级)，无法继续邀请")
          end

          parent_id = parent.id
        end

        if current_user.become_distributor!(parent_id)
          @distributor = current_user.reload
          render 'api/h5/distributors/apply'
        else
          render_error(message: '申请失败，请稍后重试')
        end
      end

      # GET /api/h5/distributors/info
      # 获取当前用户的分销商信息
      def info
        unless current_user.is_distributor?
          return render_error(message: '您还不是分销商', status: :not_found)
        end

        @distributor = current_user
        render 'api/h5/distributors/info'
      end

      # GET /api/h5/distributors/sub_distributors
      # 获取下级分销商列表
      def sub_distributors
        unless current_user.is_distributor?
          return render_error(message: '您还不是分销商', status: :forbidden)
        end

        @sub_distributors = current_user.sub_distributors
                                        .order(distributor_activated_at: :desc)
                                        .page(pagination_params[:page])
                                        .per(pagination_params[:per_page])

        render 'api/h5/distributors/sub_distributors'
      end

      # GET /api/h5/distributors/sub_distributors
      # 获取直属下级分销商列表
      def sub_distributors
        unless current_user.is_distributor?
          return render_error(message: '您还不是分销商', status: :forbidden)
        end

        @max_level = DistributionSetting.max_distributor_level
        @current_level = current_user.distributor_level
        @can_invite = @current_level < @max_level

        @tree = current_user.sub_distributors.map do |sub|
          {
            id: sub.user_no,
            name: sub.name,
            avatar: sub.image,
            level: sub.distributor_level,
            team_count: sub.team_count,
            total_commission: sub.total_commission_earned.to_f,
            activated_at: sub.distributor_activated_at
          }
        end

        render 'api/h5/distributors/sub_distributors'
      end

      # GET /api/h5/distributors/commissions
      # 获取佣金记录列表
      def commissions
        unless current_user.is_distributor?
          return render_error(message: '您还不是分销商', status: :forbidden)
        end

        status = params[:status] # pending/settled/cancelled

        @records = current_user.commission_records
                               .includes(:order)
                               .order(created_at: :desc)

        @records = @records.where(status: status) if status.present?
        @records = @records.page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/h5/distributors/commissions'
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
