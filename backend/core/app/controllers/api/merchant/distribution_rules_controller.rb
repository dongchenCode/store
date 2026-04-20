module Api
  module Merchant
    class DistributionRulesController < BaseController
      before_action :set_rule, only: [:show, :update, :destroy, :toggle]

      # GET /api/merchant/distribution_rules
      # 获取分销规则列表
      def index
        target_type = params[:target_type] # Product/Venue
        target_id = params[:target_id]

        rules = DistributionRule.order(created_at: :desc)
        rules = rules.where(target_type: target_type) if target_type.present?
        rules = rules.where(target_id: target_id) if target_id.present?
        rules = rules.page(pagination_params[:page]).per(pagination_params[:per_page])

        render_success(data: {
          list: rules.map { |r| rule_data(r) }
        }, pagination: {
          current_page: rules.current_page,
          total_pages: rules.total_pages,
          total_count: rules.total_count,
          per_page: per_page
        })
      end

      # GET /api/merchant/distribution_rules/:id
      # 获取分销规则详情
      def show
        render_success(data: rule_data(@rule))
      end

      # POST /api/merchant/distribution_rules
      # 创建分销规则
      def create
        rule = DistributionRule.new(rule_params)

        if rule.save
          render_success(
            message: '分销规则创建成功',
            data: rule_data(rule),
            status: :created
          )
        else
          render_error(
            message: '创建失败',
            errors: rule.errors.full_messages
          )
        end
      end

      # PUT /api/merchant/distribution_rules/:id
      # 更新分销规则
      def update
        if @rule.update(rule_params)
          render_success(
            message: '分销规则更新成功',
            data: rule_data(@rule)
          )
        else
          render_error(
            message: '更新失败',
            errors: @rule.errors.full_messages
          )
        end
      end

      # DELETE /api/merchant/distribution_rules/:id
      # 删除分销规则
      def destroy
        if @rule.destroy
          render_success(message: '分销规则已删除')
        else
          render_error(message: '删除失败')
        end
      end

      # POST /api/merchant/distribution_rules/:id/toggle
      # 启用/禁用分销规则
      def toggle
        @rule.update(enabled: !@rule.enabled)
        status_text = @rule.enabled? ? '启用' : '禁用'
        render_success(
          message: "规则已#{status_text}",
          data: rule_data(@rule)
        )
      end

      # GET /api/merchant/distribution_rules/settings
      # 获取分销设置
      def settings
        render_success(data: {
          rule_priority: DistributionSetting.rule_priority,
          min_withdrawal_amount: DistributionSetting.min_withdrawal_amount,
          distributor_approval_required: DistributionSetting.distributor_approval_required?,
          max_distributor_level: DistributionSetting.max_distributor_level,
          parent_share_ratio: DistributionSetting.parent_share_ratio
        })
      end

      # PUT /api/merchant/distribution_rules/settings
      # 更新分销设置
      def update_settings
        settings_params.each do |key, value|
          DistributionSetting.set(key, value)
        end

        render_success(message: '设置已更新')
      end

      private

      def set_rule
        @rule = DistributionRule.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render_error(message: '规则不存在', status: :not_found)
      end

      def rule_params
        params.require(:distribution_rule).permit(
          :target_type,
          :target_id,
          :enabled,
          :commission_type,
          :commission_value,
          :start_at,
          :end_at
        )
      end

      def settings_params
        params.require(:settings).permit(
          :rule_priority,
          :min_withdrawal_amount,
          :distributor_approval_required,
          :max_distributor_level,
          :parent_share_ratio
        )
      end

      def rule_data(rule)
        {
          id: rule.id,
          target_type: rule.target_type,
          target_id: rule.target_id,
          enabled: rule.enabled,
          level1_commission_type: rule.level1_commission_type,
          level1_commission_value: rule.level1_commission_value.to_f,
          level2_commission_type: rule.level2_commission_type,
          level2_commission_value: rule.level2_commission_value.to_f,
          start_at: rule.start_at,
          end_at: rule.end_at,
          in_period: rule.in_period?,
          created_at: rule.created_at,
          updated_at: rule.updated_at
        }
      end
    end
  end
end
