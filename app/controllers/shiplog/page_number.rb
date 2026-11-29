module Shiplog
  # The ?page= of a paginated list: 1 when missing, not a number or below 1, capped at MAX_PAGE.
  module PageNumber
    MAX_PAGE = 100_000

    private

    def page_number
      Integer(params[:page].to_s, 10, exception: false).to_i.clamp(1, MAX_PAGE)
    end
  end
end
