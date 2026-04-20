class SerialNo
  class << self
    def generate(prefix)
      # 随机序列
      "#{prefix}#{day}#{random}#{today_sec}"
    end

    # UUID + 哈希截断（碰撞概率极低）
    def uuid_hash
      uuid = SecureRandom.uuid
      Digest::SHA256.hexdigest(uuid)[0..7]  # 截取前8位
    end

    # 生成随机序列号
    # 适合低并发场景
    def random
      SecureRandom.hex(2).upcase
    end

    # 递增序列号生成器
    # 适合高并发场景
    def sequence(key)
      counter = Kredis.counter(key, expires_in: 1.second)
      res = counter.increment
      # 如无意外情况，1s内不会有超过9999个请求，宽度 4 足够
      pad_with_random_letters(res, 4)
    end

    def pad_with_random_letters(num, length)
      str = num.to_s
      pad_len = [length - str.length, 0].max
      prefix = Array('a'..'z').sample(pad_len).join
      "#{str}#{prefix}".upcase
    end

    def day
      mdy = Time.zone.now.strftime('%m%d%y')
    end

    def today_sec
      # 今日毫秒值[适合toC业务]
      # sec = (Time.zone.now.to_f * 1000).to_i - (Time.zone.now.beginning_of_day.to_f * 1000).to_i
      # 今日秒值[适合toB业务]
      sec = Time.zone.now.to_i - Time.zone.now.beginning_of_day.to_i
      # 如果是秒值，宽度为 5，如果用毫秒值，宽度应该用 8
      pad_with_random_letters(sec, 5)
    end
  end
end
