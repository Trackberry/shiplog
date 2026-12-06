module Shiplog
  class ApplicationJob < ActiveJob::Base
    MAX_RATE_LIMIT_RETRIES = 5

    # Retries any error `attempts` times with a growing wait, then logs "Giving up <what the block returns for the
    # job> after <attempts> attempts" and drops the job.
    def self.retry_then_give_up(attempts, &subject)
      retry_on StandardError, attempts:, wait: :polynomially_longer do |job, error|
        Rails.logger.error("[shiplog] Giving up #{subject.call(job)} after #{attempts} attempts: #{error.class}: #{error.message}")
      end
    end

    rescue_from Github::RateLimited do |error|
      if executions >= MAX_RATE_LIMIT_RETRIES
        Rails.error.report(error, handled: false, context: { job: self.class.name, executions: })
        raise error
      end

      retry_job wait_until: error.reset_at + 1.second
    end
  end
end
