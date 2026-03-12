class Api::BaseController < ActionController::Base
  # Disable CSRF protection for API endpoints
  # API clients (curl, mobile apps, etc.) can't use CSRF tokens
  skip_forgery_protection
end
