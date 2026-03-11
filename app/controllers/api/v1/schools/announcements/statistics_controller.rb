class Api::V1::Schools::Announcements::StatisticsController < ApplicationController
  before_action :set_school
  before_action :set_announcement

  def show
    render json: @announcement.delivery_statistics, status: :ok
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
end
