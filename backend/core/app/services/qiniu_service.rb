require 'qiniu'

class QiniuService
  class UploadError < StandardError; end

  def initialize
    @access_key = Settings.qiniu.access
    @secret_key = Settings.qiniu.secret
    @bucket = Settings.qiniu.bucket
    @host = Settings.qiniu.host

    Qiniu.establish_connection!(
      access_key: @access_key,
      secret_key: @secret_key
    )
  end

  # 生成上传凭证
  # @param key [String] 文件key（可选，不指定则由七牛生成）
  # @param expires [Integer] 凭证有效期（秒），默认3600秒
  # @param options [Hash] 额外选项
  #   - :return_body [String] 自定义返回内容
  #   - :callback_url [String] 回调URL
  #   - :callback_body [String] 回调内容
  #   - :mime_limit [String] 限制文件类型，如 "image/*"
  #   - :fsize_limit [Integer] 限制文件大小（字节）
  # @return [String] 上传凭证token
  def generate_upload_token(key: nil, expires: 3600, **options)
    put_policy = Qiniu::Auth::PutPolicy.new(@bucket, key, expires)

    # 自定义返回内容
    if options[:return_body]
      put_policy.return_body = options[:return_body]
    else
      # 默认返回文件信息
      put_policy.return_body = '{"key":$(key),"hash":$(etag),"size":$(fsize),"mimeType":$(mimeType)}'
    end

    # 回调设置
    put_policy.callback_url = options[:callback_url] if options[:callback_url]
    put_policy.callback_body = options[:callback_body] if options[:callback_body]

    # 文件限制
    put_policy.mime_limit = options[:mime_limit] if options[:mime_limit]
    put_policy.fsize_limit = options[:fsize_limit] if options[:fsize_limit]

    Qiniu::Auth.generate_uptoken(put_policy)
  end

  # 服务端直接上传文件
  # @param file [File, Tempfile, ActionDispatch::Http::UploadedFile] 文件对象
  # @param key [String] 文件key（可选）
  # @param options [Hash] 额外选项
  # @return [Hash] { key: String, hash: String, url: String }
  def upload(file, key: nil, **options)
    token = generate_upload_token(key: key, **options)

    file_path = file.respond_to?(:tempfile) ? file.tempfile.path : file.path
    key ||= generate_key(file)

    code, result, response_headers = Qiniu::Storage.upload_with_token_2(
      token,
      file_path,
      key,
      nil,  # x_vars
      bucket: @bucket
    )

    unless code == 200
      raise UploadError, "上传失败: #{result}"
    end

    {
      key: result['key'],
      hash: result['hash'],
      url: file_url(result['key'])
    }
  end

  # 删除文件
  # @param key [String] 文件key
  # @return [Boolean] 是否删除成功
  def delete(key)
    code, result = Qiniu::Storage.delete(@bucket, key)
    code == 200
  end

  # 批量删除文件
  # @param keys [Array<String>] 文件key数组
  # @return [Array] 删除结果
  def batch_delete(keys)
    ops = keys.map { |key| Qiniu::Storage.delete_op(@bucket, key) }
    Qiniu::Storage.batch(ops)
  end

  # 获取文件信息
  # @param key [String] 文件key
  # @return [Hash, nil] 文件信息
  def file_info(key)
    code, result = Qiniu::Storage.stat(@bucket, key)
    return nil unless code == 200
    result
  end

  # 生成文件访问URL
  # @param key [String] 文件key
  # @param expires [Integer] 有效期（秒），私有空间需要
  # @return [String] 文件URL
  def file_url(key, expires: nil)
    base_url = "#{@host}/#{key}"

    if expires
      # 私有空间需要签名
      Qiniu::Auth.authorize_download_url(base_url, expires: expires)
    else
      base_url
    end
  end

  # 生成图片处理URL
  # @param key [String] 文件key
  # @param options [Hash] 图片处理选项
  #   - :width [Integer] 宽度
  #   - :height [Integer] 高度
  #   - :mode [Integer] 缩放模式 (0-5)
  #   - :format [String] 输出格式 (jpg, png, webp等)
  #   - :quality [Integer] 质量 (1-100)
  # @return [String] 带图片处理的URL
  def image_url(key, **options)
    base_url = file_url(key)
    params = []

    if options[:width] || options[:height]
      mode = options[:mode] || 2
      w = options[:width]
      h = options[:height]
      params << "imageView2/#{mode}"
      params << "w/#{w}" if w
      params << "h/#{h}" if h
    end

    params << "format/#{options[:format]}" if options[:format]
    params << "q/#{options[:quality]}" if options[:quality]

    return base_url if params.empty?
    "#{base_url}?#{params.join('/')}"
  end

  private

  # 生成唯一的文件key
  def generate_key(file)
    ext = File.extname(file.respond_to?(:original_filename) ? file.original_filename : file.path)
    "#{Time.current.strftime('%Y%m%d')}/#{SecureRandom.uuid}#{ext}"
  end

  # 根据MIME类型生成key
  def generate_key_with_extension(mime_type)
    ext = Rack::Mime::MIME_TYPES.invert[mime_type] || '.bin'
    "#{Time.current.strftime('%Y%m%d')}/#{SecureRandom.uuid}#{ext}"
  end
end
