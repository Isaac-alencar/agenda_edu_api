class Api::V1::Schools::Announcements::ApprovalsController < ApplicationController
  before_action :set_school
  before_action :set_announcement

  def create
    unless @announcement.created?
      render json: { errors: [ "Announcement has already been approved" ] }, status: :unprocessable_entity
      return
    end

    if approve_announcement
      render json: @announcement, status: :ok
    end
  end

  private
    def set_school
      @school = School.find(params[:school_id])
    rescue ActiveRecord::RecordNotFound
      render json: {}, status: :not_found
    end

    def set_announcement
      @announcement = @school.announcements.find(params[:announcement_id])
    rescue ActiveRecord::RecordNotFound
      render json: {}, status: :not_found
    end

    def approve_announcement
      if @announcement.announcement_targets.empty?
        render json: { errors: [ "Cannot approve announcement without targets" ] }, status: :unprocessable_entity
        return false
      end

      @announcement.update!(status: :approved)
      @announcement.create_deliveries!
      true
    end
end
