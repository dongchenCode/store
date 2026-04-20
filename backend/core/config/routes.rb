Rails.application.routes.draw do
  # API 路由
  namespace :api do
    # 管理端
    namespace :admin do
      mount_devise_token_auth_for 'AdminUser', at: 'auth', controllers: {
        sessions: 'api/admin/auth/sessions'
      }

      # OAuth2 认证路由
      namespace :auth do
        # 获取授权 URL
        post 'oauth/:provider', to: 'oauth#authorize', as: :oauth_authorize
        # 处理授权回调（用 code 换取 token 并登录）
        post 'oauth/:provider/callback', to: 'oauth#callback', as: :oauth_callback
      end

      # 枚举选项
      resource :enums, only: [:show], controller: 'enums'

      # 控制台
      resource :dashboard, only: [:show], controller: 'dashboard'

      # 商户管理
      resources :merchants do
        member do
          post :toggle_status
          post :add_admin
        end
      end

      # 商户用户管理
      resources :merchant_users do
        member do
          post :toggle_status
          delete 'merchants/:merchant_id', action: :remove_merchant, as: :remove_merchant
          post 'merchants/:merchant_id/set_primary', action: :set_primary_merchant, as: :set_primary_merchant
        end
      end

      # 商品市场
      resources :products, only: [:index, :show] do
        member do
          post :approve
          post :reject
          post :ban
          post :unban
        end
      end

      # 分类管理
      resources :categories do
        collection do
          get :tree
        end
      end

      # 用户管理 (代客下单用)
      resources :users, only: [:index, :show] do
        member do
          get :addresses
        end
      end

      # 客户池
      resources :customers, param: :user_no, only: [:index, :show] do
        member do
          post :toggle_status
          get :orders
          get :merchant_relations
          get :coupons
        end
      end

      # 快递公司
      resources :express_companies, only: [:index] do
        collection do
          post :detect  # 智能识别快递公司
        end
      end

      # 订单管理
      resources :orders, param: :order_no, only: [:index, :show] do
        member do
          post :ship             # 发货 (添加包裹)
          post :receive          # 确认收货
          post :complete         # 完成
          post :cancel           # 取消
          patch :update_status   # 手动修改状态
          delete :clear_shipping # 清空发货信息
          get :logistics         # 查询物流信息
        end
        # 包裹管理
        resources :shipments, controller: 'order_shipments', only: [:index, :create, :update, :destroy] do
          member do
            get :tracking        # 查询单个包裹物流
            post :refresh        # 刷新物流信息
          end
        end
      end

      # 售后工单
      resources :after_sale_tickets do
        member do
          post :accept           # 接受工单
          post :approve_return   # 同意退货
          post :confirm_return   # 确认收到退货
          post :refund           # 退款
          post :exchange         # 换货
          post :reship           # 补发
          post :reject           # 拒绝
          post :close            # 完结
          post :cancel           # 取消
          post :comment          # 添加备注
          post :refresh_tracking # 刷新物流
        end
      end

      # 文件上传
      resources :uploads, only: [] do
        collection do
          post :token
        end
      end
    end

    # 商户端
    namespace :merchant do
      mount_devise_token_auth_for 'MerchantUser', at: 'auth', controllers: {
        sessions: 'api/merchant/auth/sessions'
      }

      # 枚举选项
      resource :enums, only: [:show], controller: 'enums'

      # 控制台
      resource :dashboard, only: [:show], controller: 'dashboard'

      # 商品管理
      resources :products do
        member do
          post :submit_review
          post :withdraw_review
          post :unpublish
        end
      end

      # 自定义字段管理
      resource :custom_fields, only: [:show, :update]

      # 文件上传
      resources :uploads, only: [] do
        collection do
          post :token
        end
      end

      # 快递公司
      resources :express_companies, only: [:index] do
        collection do
          post :detect  # 智能识别快递公司
        end
      end

      # 订单管理
      resources :orders, param: :order_no, only: [:index, :show] do
        collection do
          get :export_fields      # 获取可导出字段
          post :export            # 导出订单
          post :import_shipping   # 导入发货
          get :import_template    # 下载导入模板
        end
        member do
          post :ship             # 发货 (添加包裹)
          delete :clear_shipping # 清空发货信息
          post :receive          # 确认收货
          post :complete         # 完成
          get :logistics         # 查询物流信息
        end
        # 包裹管理
        resources :shipments, controller: 'order_shipments', only: [:index, :create, :update, :destroy] do
          member do
            get :tracking        # 查询单个包裹物流
            post :refresh        # 刷新物流信息
          end
        end
      end

      # 售后工单
      resources :after_sale_tickets do
        member do
          post :accept           # 接受工单
          post :approve_return   # 同意退货
          post :confirm_return   # 确认收到退货
          post :refund           # 退款
          post :exchange         # 换货
          post :reship           # 补发
          post :reject           # 拒绝
          post :close            # 完结
          post :cancel           # 取消
          post :comment          # 添加备注
          post :refresh_tracking # 刷新物流
        end
      end

      # 客户池
      resources :customers, param: :user_no, only: [:index, :show] do
        member do
          get :orders
          get :coupons
          post :upgrade_to_distributor
        end
      end

      # 商品市场（卖同款）
      resources :marketplace, only: [:index, :show] do
        member do
          post :copy
        end
      end

      # 分类（只读）
      resources :categories, only: [:index]

      # 会场管理
      resources :venues, param: :id do
        collection do
          get :sections
        end
        member do
          post :add_products
          delete :remove_product
          post :reorder_products
          get :products
        end
      end

      # 优惠券管理
      resources :coupons do
        member do
          post :activate   # 激活
          post :pause      # 暂停
          post :finish     # 结束
          post :distribute # 定向发放
        end
      end

      # 分销规则管理
      resources :distribution_rules do
        member do
          post :toggle
        end
        collection do
          get :settings
          put :settings, action: :update_settings
        end
      end

      # 分销商管理
      resources :distributors, only: [:index, :show] do
        member do
          get :commissions
          get :sub_distributors
        end
      end

      # 客服链接管理
      resources :customer_service_links do
        collection do
          post :reorder
        end
      end

      # 轮播图管理
      resources :banners do
        member do
          post :toggle_status
        end
      end
    end

    # H5 客户端 (C端用户)
    namespace :h5 do
      mount_devise_token_auth_for 'User', at: 'auth', controllers: {
        sessions: 'api/h5/auth/sessions'
      }

      # 第三方嵌入登录
      post 'auth/embed/generate_link', to: 'auth/embed#generate_link'
      post 'auth/embed/exchange_token', to: 'auth/embed#exchange_token'

      # 微信 JS SDK 配置
      get 'wechat/js_config', to: 'wechat#js_config'

      # 客服
      get 'customer_service/random', to: 'customer_service#random'

      # 发送验证码
      post 'verification_codes/send', to: 'verification_codes#send_code'

      # 首页
      get 'home', to: 'home#index'

      # 分类
      resources :categories, only: [:index, :show] do
        member do
          get 'products'
        end
      end

      # 商品
      resources :products, only: [:index, :show]

      # 购物车
      resource :cart, only: [:show], controller: 'carts' do
        delete '/', action: :clear
        resources :items, only: [:create, :update, :destroy], controller: 'carts'
        post 'batch_destroy', action: :batch_destroy
      end

      # 会场
      resources :venues, only: [:index, :show] do
        member do
          get 'products'
        end
      end

      # 订单
      resources :orders, only: [:index, :show, :create], param: :id do
        member do
          put 'receive'
          put 'cancel'
          post 'pay'
        end
      end

      # 收货地址
      resources :addresses do
        member do
          put 'set_default'
        end
      end

      # 售后工单
      resources :after_sale_tickets, only: [:index, :show, :create], param: :id do
        member do
          put 'cancel'
          put 'submit_return'
        end
      end

      # 快递公司
      resources :express_companies, only: [] do
        collection do
          post :detect
        end
      end

      # 优惠券
      resources :coupons, only: [:index, :show] do
        member do
          post :receive  # 领取优惠券
        end
      end

      # 我的优惠券
      get 'my_coupons', to: 'coupons#my_coupons'
      # 可用优惠券（结算时使用）
      post 'available_coupons', to: 'coupons#available_coupons'

      # 分销商
      get 'distributors/invitation/:code', to: 'distributors#show_invitation'
      post 'distributors/apply', to: 'distributors#apply'
      get 'distributors/info', to: 'distributors#info'
      get 'distributors/sub_distributors', to: 'distributors#sub_distributors'
      get 'distributors/commissions', to: 'distributors#commissions'

      # 文件上传
      resources :uploads, only: [] do
        collection do
          post :token
        end
      end
    end

    # 第三方回调
    namespace :callback do
      post 'kuaidi100', to: 'kuaidi100#push'
    end

    # 开放 API（第三方接入）
    namespace :open do
      # 商品
      post 'products', to: 'products#index'
    end
  end

  # 健康检查
  get 'up' => 'rails/health#show', as: :rails_health_check

  # Sidekiq 管理界面
  mount Sidekiq::Web => '/sidekiq'
end
