module Api
  module V1
    class BaseController < ApplicationController
      before_action :ensure_json_request

      private

      def ensure_json_request
        return if request.content_type&.include?("application/json") || request.get?

        render_error(
          status: :unsupported_media_type,
          code: "UNSUPPORTED_MEDIA_TYPE",
          message: "Content-Type must be application/json"
        )
      end
    end
  end
end
