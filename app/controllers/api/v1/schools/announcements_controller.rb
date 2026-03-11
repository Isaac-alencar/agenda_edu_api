class Api::V1::Schools::AnnouncementsController < ApplicationController
  before_action :set_school
  before_action :set_announcement, only: %i[ show update destroy ]

  def index
    @announcements = @school.announcements.ordered.limit(30)
    render json: @announcements
  end

  def create
    # NOTE: Missing endpoint to confirm school_announcement delivery
    # NOTE: When confirmed it triggers a job to perform the real delivery for each student and it's parents
    # NOTE: No duplicates; processing in background; (sidekiq or solid_queue?)
    @announcement = @school.announcements.build(announcement_params)

    if @announcement.save
      build_targets
      attach_files if params[:attachments].present?

      if @announcement.announcement_targets.empty?
        @announcement.destroy
        render json: { errors: [ "At least one target is required" ] }, status: :unprocessable_entity
      else
        render json: @announcement, status: :created
      end
    else
      render json: { errors: @announcement.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def show
    render json: @announcement
  end

  def update
    if @announcement.update(announcement_params)
      render json: @announcement
    else
      render json: { errors: @announcement.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @announcement.destroy
    head :no_content
  end

  private
    def set_school
      @school = School.find(params[:school_id])
    rescue ActiveRecord::RecordNotFound
      render json: {}, status: :not_found
    end

    def set_announcement
      @announcement = @school.announcements.find(params[:id])
    end

    def announcement_params
      params.require(:announcement).permit(:content, :status)
    end

    def build_targets
      if params[:target_school].present?
        @announcement.announcement_targets.create(target: @school)
      end

      build_association_targets(:target_klass_ids, :klasses) if params[:target_klass_ids].present?
      build_association_targets(:target_student_ids, :students) if params[:target_student_ids].present?
    end

    def build_association_targets(param_key, association_name)
      Array(params[param_key]).each do |id|
        record = @school.public_send(association_name).find(id)
        @announcement.announcement_targets.create(target: record)
      end
    end

    def attach_files
      Array(params[:attachments]).each do |file|
        @announcement.attachments.attach(file)
      end
    end
end
