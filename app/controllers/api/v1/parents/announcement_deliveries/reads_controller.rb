class Api::V1::Parents::AnnouncementDeliveries::ReadsController < ApplicationController
  before_action :set_parent
  before_action :set_announcement_delivery

  def create
    if @announcement_delivery.read?
      render json: { errors: [ "Announcement has already been read" ] }, status: :unprocessable_entity
      return
    end

    @announcement_delivery.mark_as_read!
    render json: @announcement_delivery, status: :ok
  end

  private
    def set_parent
      @parent = Parent.find(params[:parent_id])
    rescue ActiveRecord::RecordNotFound
      render json: {}, status: :not_found
    end

    def set_announcement_delivery
      @announcement_delivery = @parent.announcement_deliveries.find(params[:announcement_delivery_id])
    rescue ActiveRecord::RecordNotFound
      render json: {}, status: :not_found
    end
end
