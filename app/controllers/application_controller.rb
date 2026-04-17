class ApplicationController < ActionController::API
  include ActionController::MimeResponds
  include Pundit::Authorization
  include Pagy::Backend

  # Authentication
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?

  # Error Handling
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :record_invalid
  rescue_from Pundit::NotAuthorizedError, with: :forbidden
  rescue_from ActionController::ParameterMissing, with: :bad_request
  rescue_from ArgumentError, with: :bad_request

  attr_accessor :current_request_id

  around_action :set_current_attributes

  private

  def set_current_attributes
    Current.user = current_user
    Current.request_id = request.request_id
    yield
  ensure
    Current.reset
  end

  def record_not_found(exception)
    render_error(
      status: :not_found,
      code: "RESOURCE_NOT_FOUND",
      message: exception.message
    )
  end

  def record_invalid(exception)
    render_error(
      status: :unprocessable_entity,
      code: "VALIDATION_FAILED",
      message: "Validation failed",
      errors: exception.record.errors.as_json
    )
  end

  def forbidden(exception)
    render_error(
      status: :forbidden,
      code: "FORBIDDEN",
      message: "You are not authorized to perform this action"
    )
  end

  def bad_request(exception)
    render_error(
      status: :bad_request,
      code: "BAD_REQUEST",
      message: exception.message
    )
  end

  def render_success(data:, status: :ok, meta: {})
    response_body = { data: data, meta: meta }
    response_body[:meta][:timestamp] = Time.current.iso8601
    render json: response_body, status: status
  end

  def render_collection(resource, serializer:, status: :ok, **options)
    pagy, records = pagy(resource)
    render json: {
      data: serializer.render_as_json(records, **options),
      meta: {
        pagination: pagy_metadata(pagy),
        timestamp: Time.current.iso8601
      }
    }, status: status
  end

  def render_error(status:, code:, message:, errors: nil)
    body = { error: { code: code, message: message } }
    body[:error][:details] = errors if errors
    render json: body, status: status
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:first_name, :last_name, :time_zone])
    devise_parameter_sanitizer.permit(:account_update, keys: [:first_name, :last_name, :avatar_url, :time_zone])
  end
end
