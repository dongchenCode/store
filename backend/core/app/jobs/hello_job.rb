# frozen_string_literal: true

class HelloJob
  include Sidekiq::Job

  sidekiq_options queue: :default, retry: 3

  def perform
    Rails.logger.info "[HelloJob] done."
  end
end
