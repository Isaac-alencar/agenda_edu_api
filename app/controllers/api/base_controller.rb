class Api::BaseController < ActionController::Base
  # Disable CSRF protection for API endpoints
  # API clients (curl, mobile apps, etc.) can't use CSRF tokens
  skip_forgery_protection

  # Ensure all responses are JSON, not HTML
  before_action :set_default_format

  # Prevent Rails from showing HTML debug pages in development
  # Force JSON error responses for API endpoints
  def show_detailed_exceptions?
    false
  end

  # Handle common exceptions with JSON responses
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :record_invalid
  rescue_from ActionController::ParameterMissing, with: :parameter_missing
  rescue_from StandardError, with: :internal_server_error

  private
    def set_default_format
      request.format = :json
    end

    def record_not_found(exception)
      render json: { error: "Record not found", message: exception.message }, status: :not_found
    end

    def record_invalid(exception)
      render json: { error: "Validation failed", errors: exception.record.errors.full_messages }, status: :unprocessable_entity
    end

    def parameter_missing(exception)
      render json: { error: "Missing parameter", message: exception.message }, status: :bad_request
    end

    def internal_server_error(exception)
      render json: { error: "Internal server error", message: "Something went wrong" }, status: :internal_server_error
    end
end
