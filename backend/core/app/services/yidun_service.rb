class YidunService
  def initialize
    @secret_key = Settings.yidun.secret_key
    @secret_id = Settings.yidun.secret_id
    @captcha_id = Settings.yidun.captcha_id
  end

  # 校验接口
  # 请求参数: {
  #   validate(string)[必填]:提交二次校验的验证数据，即NECaptchaValidate值。只能校验成功一次，重复校验会返回校验不通过。有效时长默认20分钟，可在官网配置为1~20分钟,
  #   user(string)[必填]:用户信息，可以填空值或一个定值，建议传用户账户便于后续定位数据！
  # }
  #
  # 响应参数: {
  #   result(boolean)[必填]:验证码最终判定结果，以此字段为准：true：校验通过，false：校验不通过,
  #   error(int)[必填]:错误码,
  #   msg(string)[必填]:错误描述信息,
  #   phone(string):仅限于短信上行验证码类型，返回用户发送上行短信成功后的手机号,
  #   captchaType(string):用于返回验证码类型，需要配置是否返回,
  #   token(string):用于返回验证流程token，需要配置是否返回,
  #   sdkReduce(string):用于标识是否走降级策略，需要配置是否返回,
  #   extraData(string):返回业务方在初始化时传入的extraData内容，详见web接入参数配置。
  # }
  #
  # 错误码参照:
  # {
  #   0: 无异常,
  #   415: 签名校验错误,
  #   419: 参数校验错误，例如参数类型错误、参数值错误、必填项为空等,
  #   430: qps超限,
  #   421: 验证码版本不匹配
  # }
  def verify(options)
    params = common_params.merge(options)
    params[:signature] = generate_sign(params)
    response = HTTParty.post(
      'https://c.dun.163.com/api/v2/verify',
      headers: { 'Content-Type' => 'application/x-www-form-urlencoded' },
      body: params
    )

    raise "[#{response.code}]: #{response.body}" unless response.success?

    parse_api_data JSON.parse(response.body)
  end

  def parse_api_data(data)
    unless data['error'] == 0
      raise "yidun: [#{data['error']}]: #{data['msg']}"
    end

    data
  end

  # 通用参数``
  def common_params
    {
      version: "v2", # 版本号
      captchaId: @captcha_id,
      timestamp: Time.now.to_i, # 时间戳
      secretId: @secret_id, # 网易secret_id
      nonce: rand(99_999_999) # 随机数
    }
  end

  # 生成签名
  # 对所有请求参数（不包括 signature 参数），按照参数名ASCII码表升序顺序排序。如：foo=1， bar=2， foo_bar=3， baz=4 排序后的顺序是 bar=2， baz=4， foo=1， foobar=3
  # 将排序好的参数名和参数值构造成字符串，格式为：key1+value1+key2+value2… 。根据上面的示例得到的构造结果为：bar2baz4foo1foobar3
  # 选择与 secretId 配对的 secretKey ，加到上一步构造好的参数字符串之后，如 secretKey=6308afb129ea00301bd7c79621d07591 ，则最后的参数字符串为 bar2baz4foo1foobar36308afb129ea00301bd7c79621d07591。
  # 把上一步拼装好的字符串采用 utf-8 编码，使用 MD5 算法对字符串进行摘要，计算得到 signature 参数值（小写），将其加入到接口请求参数中即可。MD5 是128位长度的摘要算法，用十六进制表示，一个十六进制的字符能表示4 个位，所以签名后的字符串长度固定为32个十六进制字符。
  def generate_sign(options)
    content = options.sort.map { |k, v| "#{k}#{v}" }.join
    content = "#{content}#{@secret_key}"
    Digest::MD5.hexdigest(content)
  end
end
