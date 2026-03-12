class Api::V1::Parents::AnnouncementDeliveriesController < Api::BaseController
  before_action :set_parent

  def index
    @deliveries = @parent.announcement_deliveries
                         .ordered
                         .includes(:school_announcement)
                         .limit(50)
    render json: @deliveries, include: :school_announcement
  end

  private
    def set_parent
      @parent = Parent.find(params[:parent_id])
    rescue ActiveRecord::RecordNotFound
      render json: {}, status: :not_found
    end
end
