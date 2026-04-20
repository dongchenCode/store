# frozen_string_literal: true

module Api
  module Callback
    class Kuaidi100Controller < BaseController
      # POST /api/callback/kuaidi100
      # 快递100推送回调
      def push
        # Qywx 打印 debug 日志
        Qywx.debug("Received Kuaidi100 callback: params=#{params.to_unsafe_h.to_json}")

        param_str = params[:param]
        sign = params[:sign]
        company_code = nil
        tracking_no = nil

        if param_str.blank?
          return render json: { result: false, returnCode: '400', message: '参数为空' }
        end

        begin
          param = JSON.parse(param_str)
        rescue JSON::ParserError
          return render json: { result: false, returnCode: '400', message: '参数格式错误' }
        end

        last_result = param['lastResult']
        unless last_result
          return render json: { result: true, returnCode: '200', message: '成功' }
        end

        company_code = last_result['com']
        tracking_no = last_result['nu']

        # 查找对应的包裹（订单物流）
        shipment = OrderShipment.find_by(shipping_company: company_code, shipping_no: tracking_no)

        # 查找对应的售后工单物流（退货/换货）
        ast_shipment = AfterSaleTicketShipment.find_by(shipping_company: company_code, tracking_number: tracking_no) unless shipment

        if shipment.nil? && ast_shipment.nil?
          Rails.logger.warn "[Kuaidi100Callback] 未找到匹配记录: company=#{company_code}, tracking=#{tracking_no}"
          return render json: { result: true, returnCode: '200', message: '成功' }
        end

        state = last_result['state'].to_s
        state_text = Kuaidi100Service::STATE_MAP[state] || '未知'

        # 更新订单物流
        if shipment
          verify_and_update_shipment(shipment, param_str, sign, last_result, state, state_text, param)
        end

        # 更新售后工单物流
        if ast_shipment
          verify_and_update_ast_shipment(ast_shipment, param_str, sign, last_result, state, state_text)
        end

        # 所有包裹签收后自动确认收货
        auto_receive_order(shipment) if shipment&.signed?

        render json: { result: true, returnCode: '200', message: '成功' }
      rescue StandardError => e
        ExceptionLogger.log(e, context: {
          controller: self.class.name,
          action: action_name,
          company: company_code,
          tracking_no: tracking_no
        })

        # 返回成功避免重复推送
        render json: { result: true, returnCode: '200', message: '成功' }
      end

      private

      def verify_and_update_shipment(shipment, param_str, sign, last_result, state, state_text, param)
        if sign.present? && shipment.subscription_salt.present?
          unless Kuaidi100Service.verify_push_sign(param_str: param_str, sign: sign, salt: shipment.subscription_salt)
            Rails.logger.warn "[Kuaidi100Callback] 包裹签名验证失败: #{shipment.id}"
            return
          end
        end

        shipment.update_tracking!(data: last_result, state: state, state_text: state_text)
        Rails.logger.info "[Kuaidi100Callback] 包裹 #{shipment.id} (订单 #{shipment.order_no}) 物流更新: #{state_text} (monitoring: #{param['status']})"
      end

      # 所有包裹签收后自动确认收货
      def auto_receive_order(shipment)
        order = shipment.order
        return unless order.can_receive?
        return unless order.all_shipments_signed?

        order.receive!
        Rails.logger.info "[Kuaidi100Callback] 订单 #{order.order_no} 所有包裹已签收，自动确认收货"
      rescue StandardError => e
        Rails.logger.error "[Kuaidi100Callback] 自动确认收货失败 #{shipment.order_no}: #{e.message}"
      end

      def verify_and_update_ast_shipment(ast_shipment, param_str, sign, last_result, state, state_text)
        if sign.present? && ast_shipment.subscription_salt.present?
          unless Kuaidi100Service.verify_push_sign(param_str: param_str, sign: sign, salt: ast_shipment.subscription_salt)
            Rails.logger.warn "[Kuaidi100Callback] 工单物流签名验证失败: #{ast_shipment.id} (#{ast_shipment.shipping_type})"
            return
          end
        end

        ast_shipment.update_tracking!(data: last_result, state: state, state_text: state_text)
        Rails.logger.info "[Kuaidi100Callback] 工单 #{ast_shipment.after_sale_ticket.ticket_no} #{ast_shipment.shipping_type} 物流更新: #{state_text}"
      end
    end
  end
end
