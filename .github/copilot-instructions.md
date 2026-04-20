# 项目开发基本规范

## 前端UI开发规范

### 核心原则

- **功能优先美学**：所有视觉设计必须服务于功能实用性，去除纯装饰性元素
- **极简主义执行**：遵循less is more原则，仅保留必要界面元素
- **系统性一致性**：确保所有组件遵循统一的视觉语言

### 视觉规范

- **色彩方案**：纯色背景，无渐变效果
- **视觉效果**：
  - 完全扁平化设计，避免拟物化效果
  - 不使用渐变、光泽、纹理等装饰
  - 阴影使用限制：轻微阴影或无阴影，仅用于必要的层次区分

### 交互规范

- **简洁直观**：界面布局应简洁明了，用户操作路径最短
- **响应迅速**：确保界面交互反馈及时，提升用户体验
- **一致性**：所有交互元素应遵循统一的设计语言和行为
- **可访问性**：遵循基本的可访问性标准，确保所有用户均能顺利使用界面
- **移动端适配**：确保界面在不同设备和屏幕尺寸下均能良好展示和操作
- **组件复用**：优先使用已有设计系统或组件库，减少自定义组件，确保一致性
- **性能优化**：确保界面加载和交互性能良好，避免不必要的资源消耗
- **用户反馈**：在关键操作后提供明确的用户反馈，如成功、错误提示等

### PC 端设计参考资源

- **风格参考**：Notion 、Linear
- **业务场景**：企业管理后台，CRM 系统，OA 系统
- **UI框架**：Vuetify 3

### 移动端设计参考资源

- **风格参考**：微信小程序、支付宝小程序、滴滴出行
- **业务场景**：商户端移动管理，用户端移动应用
- **UI框架**：Vant UI

## 前端工程化准则

### 前端基本技术栈

- **框架**：Vue3
- **构建工具**：Vite7
- **包管理**：yarn4 + workspace
- **开发语言**：TypeScript（根据实际项目需求不同，也可能不使用 TypeScript）
- **UI 框架**：管理端和商户端使用 Vuetify3，移动端的 H5 网页使用 Vantui

### 前端工程组织形式

- 前端项目位于 `frontend` 目录中，包含一个或多个前端项目，受 yarn workspace 管理

### 代码质量与逻辑约束

- **组件原子化**：单个文件的长度要考虑人力阅读的舒适范围，复杂逻辑必须抽离。
- **类型安全**：如果使用了 Typescript，禁止使用 `any`。所有 API 响应必须定义对应的 `interface` 或 `type`。
- **状态管理**：优先使用 URL 状态或局部状态；全局状态仅限用户信息或全局配置。
- **无障碍**：所有交互元素必须符合 WCAG 2.1 标准，包含 aria-label 和正确的焦点态。
- **间距**：所有 margin/padding 必须是 4px (1rem/4) 的倍数。

### API 请求与响应规范

- **统一调用**：禁止直接使用 `fetch` 或 `axios.get`。必须包装有统一的 axios API 客户端，统一处理请求和响应。
- **结构约定**：API 必须遵循固定交互结构。

  ```json
    // 成功如下
    {
      "success": true,
      "message": "your message",
      "data": ....
      "meta": {
        "request_id": "dab77f79-f233-49c7-9f51-f1129745ce5a",
        "timestamp": "2026-01-30T10:59:53+08:00",
        // 如果有分页才有 pagination 字段
        "pagination": {
          "current_page": 1,
          "per_page": 1,
          "total_pages": 1,
          "total_count": 1
        }
      }
    }
    // 失败如下
    {
      "success": false,
      "message": "your message",
      "error": "错误简单描述",
      "errors": ["错误 1", "错误 2"],
      "meta": {
        "request_id": "dab77f79-f233-49c7-9f51-f1129745ce5a",
        "timestamp": "2026-01-30T10:59:53+08:00",
      }
    }
    ```

- **Loading 处理**：所有异步请求必须处理加载状态（如使用 `isLoading` 变量或 Skeleton 骨架屏）。

### 错误处理 (Error Handling)

- **捕获策略**：针对 API 请求，交由 axios API 客户端统一处理。
- **用户提示**：
  - 使用统一的全局错误处理器展示错误信息，禁止在各个模块内自行弹出错误提示。
  - 错误信息应简洁明了，避免技术细节暴露给用户。
  - 一般错误使用 Toast 提示，严重错误（如权限不足）使用 Dialog 弹窗。
  - 后端 API 返回的错误信息应优先展示 `message` 字段内容，且需要显示 `error`， 或许可以第一排显示 message，第二排显示 error。
  - 错误信息需要打印到控制台， 包括 `message + error + errors`，方便调试。
- **表单验证**：使用 `Zod` 或 `Yup` 进行 Schema 验证，错误需实时反馈在 Input 下方。

### 前端工作检查

- 完成工作后，请确保代码符合上述前端工程化准则。
- 进行代码审查时，请重点检查代码是否遵循这些准则。
- API 的请求响应以及异常处理，请确保符合统一的规范和风格。

## Rails 开发规范

### 后端工程的组织形式

- 后端项目位于 `backend` 目录中，包含一个或多个后端项目
- 目前后端项目主要是 `core` 项目，是一个基于 Rails 的后端服务，提供主要的 API 功能
- 后续可能会有其他后端项目，可能是基于 Rails 的，也可能是其他技术栈的，视具体业务需求而定

### 很有可能用到的工具类

以下文件位于 `lib` 目录下，提供了一些常用的工具类，可能会在后端开发过程中用到：

- `lib/serial_no.rb`：用于生成唯一的序列号
- `lib/api_response.rb`：用于构建统一的 API 响应格式
- `lib/exception_logger.rb`：用于记录异常日志

### API 设计规范

- **结构约定**：API 必须遵循固定交互结构。

  ```json
    // 成功如下
    {
      "success": true,
      "message": "your message",
      "data": ....
      "meta": {
        "request_id": "dab77f79-f233-49c7-9f51-f1129745ce5a",
        "timestamp": "2026-01-30T10:59:53+08:00",
        // 如果有分页才有 pagination 字段
        "pagination": {
          "current_page": 1,
          "per_page": 1,
          "total_pages": 1,
          "total_count": 1
        }
      }
    }
    // 失败如下
    {
      "success": false,
      "message": "your message",
      "error": "错误简单描述",
      "errors": ["错误 1", "错误 2"],
      "meta": {
        "request_id": "dab77f79-f233-49c7-9f51-f1129745ce5a",
        "timestamp": "2026-01-30T10:59:53+08:00",
      }
    }
    ```

- **并非 RESTful API**：允许根据实际业务需求设计非 RESTful 的 API 端点，但需确保清晰易懂。
- **HTTP Request Method**：针对 api/open | api/public 这种开放接口，全部使用 POST 方法，避免敏感信息暴露在 URL 中。
- **API 目录结构划分**：
  - `api/public`：对外开放的 API，全部需要白名单校验
  - `api/admin`：管理端使用的 API
- **API 路由参数**：
  - 侧重业务的 API，路由参数应该避免使用数据库主键 id，优先使用业务 id（如 uid）进行标识
  - 例如，使用 `/api/merchant/users/:uid` 而非 `/api/merchant/users/:id`

### app/controllers/api 目录规范

- **控制器基类**：
  - 每个命名空间下的控制器均继承自对应的基类，例如 `Api::Open::BaseController`，它应该是 `/app/controllers/api/open` 目录下的基类，以便统一处理认证、错误处理等逻辑
  - `app/controllers/api/base_controller.rb`：所有 API 控制器的基类，包含通用逻辑
- **特殊情况**：
  - 某些特殊控制器，比如 devise 自定义 controller，继承的可能不是基类，但仍需遵循 API 设计规范

### API 响应规范

- **Jbuilder 使用**：所有 API 响应均使用 Jbuilder 构建，确保响应格式统一
- **分页处理**：对于返回列表的 API，使用 `kaminari` 进行分页，并在响应中包含分页信息
- **简单响应**：
  - 可以直接利用 `app/controllers/concerns/api_error_handler.rb` 提供的 `render_success` 方法
  - 例如：

    ```ruby
    render_success(message: '操作成功', data: @resource)
    ```

- **复杂响应**：
  - 对于复杂的响应结构，可以自定义 Jbuilder 视图文件
  - 例如，创建 `core/app/views/api/merchant/resources/show.json.jbuilder` 文件
  - 在控制器中调用：

    ```ruby
    render 'api/merchant/resources/show'
    ```

  - 仍需要保证具备规范字段
- **涉及的工具类**： `lib/api_response.rb` 包含了构建 API 响应的辅助方法

### Controller 异常处理规范

- **统一异常处理**：所有控制器均应包含统一的异常处理机制，使用 `app/controllers/concerns/api_error_handler.rb` 中的模块（实际在 `app/controllers/api/base_controller.rb` 基类已包含该模块）；包含了全局异常兜底处理
- **统一异常渲染**：
  - 所有异常均应通过统一的格式返回给客户端，确保前端能够正确解析和处理错误信息
  - `core/app/views/api/shared/error.json.jbuilder` 包含了通用的错误返回格式
- **控制器各自的异常处理**：
  - 针对业务中遇到的提示性错误，可以在各自的控制器中定义特定的异常处理逻辑，核心在于利用 `app/controllers/concerns/api_error_handler.rb` 提供的 `render_error` 方法
  - 例如，处理 `订单未找到`

    ```ruby
    render_error(message: '订单不存在', status: :not_found)
    ```  

  - 例如，处理 `登录失败`

    ```ruby
    render_error(
      message: 'Login failed',
      error: 'Invalid email or password',
      status: :unauthorized
    )
    ```

  - 例如，处理参数错误

    ```ruby
    render_error(
      message: '参数错误',
      errors: ['用户名不能为空', '密码长度不足'],
      status: :bad_request
    )
    ```

  - 例如，处理一般业务提示

    ```ruby
    render_error(
      message: '退款金额必须大于0',
      status: :unprocessable_content
    )
    ```

- **只处理意料内的异常**：控制器中只处理预期内的业务异常，其他未捕获的异常均交由全局异常处理机制处理

### 异常记录工具类

- **异常记录**：如果需要对异常做记录，使用 `lib/exception_logger.rb.rb` 进行异常日志记录

### 自定义异常的抛出

- **业务异常**：在业务逻辑中，遇到需要抛出异常的情况时，可以自定义异常类并抛出，便于业务内部处理或者控制器层面处理
- **示例**：

  ```ruby
  class OrderNotFoundError < StandardError; end

  def find_order(order_id)
    order = Order.find_by(id: order_id)
    raise OrderNotFoundError, "Order with ID #{order_id} not found" unless order

    order
  end
  ```

### 简单业务异常的抛出

- **raise 简单异常** 对于一些简单的业务异常，可以直接使用 `raise` 抛出异常，并在业务层或控制器中捕获处理
- **示例**：

  ```ruby
  def process_payment(amount)
    raise '支付金额必须大于0' if amount <= 0

    # 处理支付逻辑
  end
  ```

## ActiveRecord 模型使用规范

### 枚举翻译支持

- **涉及的 concern**：
  - `app/models/concerns/enum_translate.rb`：提供枚举翻译功能的 concern。
- **使用方法**：
  - 在模型中引入 `EnumTranslate` concern。
  - 使用 `enum_translate` 方法定义需要翻译的枚举字段及其对应的翻译逻辑。
- **示例**：

  ```ruby
    class Order
      include EnumTranslate

      enum status: { pending_payment: 0, paid: 1 }

      translates_enum :status
    end

    # 使用示例：
    Order.human_status(:paid)           # => "已支付"
    order.human_status                  # => "已支付"（当前实例的状态）
    Order.status_options                # => [["待支付", "pending_payment"], ["已支付", "paid"], ...]
    Order.status_options_for_select     # => [{ text: "待支付", value: "pending_payment" }, ...]
  ```

- **多语言支持**：翻译内容存放在 `config/locales/enums.zh-CN.yml` 文件中，支持多语言翻译。

### 关系型数据库表设计规范

- **时间戳字段**：
  - 所有表必须包含 `created_at` 和 `updated_at` 时间戳字段，使用 Rails 默认的时间戳管理。
- **id 必定是主键**：
  - 所有表的主键均为 `id` 字段，使用 ActiveRecord 的默认配置。
- **不在数据库层面使用外键**：
  - 避免在数据库层面使用外键约束，所有关联关系均通过 ActiveRecord 的关联机制管理。
- **业务 id**：
  - 对于需要业务唯一标识的字段，使用 `uid` 或类似命名，确保其在业务逻辑中的唯一性。
  - `uid` 的生成逻辑应在模型的 `before_create` 回调中实现，确保每次创建记录时生成唯一的业务 id。
  - 可能业务 id 是多字段表示的，比如 User 模型会用 `provider + uid` 作为业务唯一标识。
- **业务 id 的生成**：
  - `lib/serial_no.rb`：用于生成唯一的序列号。
  - `BSON::ObjectId.new.to_s`：使用 BSON 库生成唯一的业务 id。
- **模型与模型的关联**：
  - 合理使用 ActiveRecord 的关联方法（如 `belongs_to`、`has_many`、`has_one` 等）定义模型之间的关系。
  - 避免使用复杂的关联链，保持模型关系的清晰和易于维护。
  - 对于侧重于业务数据的表，优先考虑使用业务 id 进行关联，而非数据库主键 id。

### 缓存使用规范

#### 优先使用 Rails.cache

- development 环境，需要开发者手动开启缓存功能，`rails dev:cache`。
- production 环境，默认开启缓存功能，确保 `config/environments/production.rb` 中 `config.action_controller.perform_caching = true`。
- production 环境，当前配置是 `:redis_cache_store`，需要确保 Redis 服务可用。
- 对于简单的缓存操作，建议采用 Rails.cache 操作缓存

  ```ruby
  Rails.cache.fetch("cache_key", expires_in: 12.hours) do
    # 计算或查询数据的代码
  end
  ```

  ```ruby
  Rails.cache.write("cache_key", value, expires_in: 12.hours)
  Rails.cache.read("cache_key")
  Rails.cache.delete("cache_key")
  ```

#### Kredis 操作缓存

- Gemfile 中引用了 kredis，可以使用 kredis 进行更复杂的缓存操作
- 针对复杂的缓存操作，建议采用 Kredis 操作缓存

  ```ruby
  # 定义 kredis 缓存
  class User
    include Kredis::Attributes

    kredis_string :profile_data, expires_in: 12.hours
    kredis_list :recent_activities, expires_in: 6.hours
    kredis_hash :settings, expires_in: 24.hours
  end

  # 使用 kredis 缓存
  user = User.find(1)
  user.profile_data.value = "some profile data"
  user.recent_activities << "logged in"
  user.settings["theme"] = "dark"
  ```

  ```ruby
  # 非 Model 使用 kredis
  counter = Kredis.counter(key, expires_in: 1.second)
  Kredis.string(key, expires_in: 5.minutes).value = code
  ```

#### 缓存失效策略

- 设置合理的过期时间，避免缓存数据长期不更新
- 对于频繁更新的数据，考虑使用较短的过期时间或不缓存
- 在数据更新时，确保及时清除或更新相关缓存

### HTTParty 使用规范

- **使用包装类**：禁止直接在业务代码中使用 HTTParty。必须通过自定义的包装类（如 `lib/httparty_base.rb`）进行调用，以确保请求和响应日志的统一记录。
- **日志记录**：确保所有 HTTParty 请求和响应均记录在日志中，便于调试和监控。
- **错误处理**：所有 HTTParty 请求必须包含错误处理逻辑，捕获网络错误、超时等异常情况，并进行适当处理。
- **超时设置**：根据业务需求，合理设置请求的超时时间，防止请求长时间挂起。
- **重试机制**：对于可能失败的请求，考虑实现重试机制，但要避免无限重试。
- **响应验证**：对 HTTParty 返回的响应进行验证，确保数据格式和内容符合预期。

#### 已有的包装类

- `lib/httparty_base.rb`：封装了 HTTParty 的基本请求方法，包含日志记录和错误处理功能。所有对外 HTTP 请求应通过此类进行。

#### 已有的 HTTParty 日志 formatter

- `lib/httparty/thorough_logger_formatter.rb`：用于格式化 HTTParty 请求和响应的日志输出，确保日志信息清晰易读。