module SchoolAnnouncement::Deliverable
  extend ActiveSupport::Concern

  included do
    has_many :announcement_targets, dependent: :destroy
    has_many :announcement_deliveries, dependent: :destroy
    has_many :parents, through: :announcement_deliveries
  end

  # Enqueue background job(s) to create delivery records
  # Splits large batches into multiple jobs for better performance
  def create_deliveries_async
    parent_ids = collect_target_parent_ids.uniq
    return if parent_ids.empty?

    # Split into batches of 5000 to avoid overwhelming single jobs
    parent_ids.each_slice(5000) do |batch|
      CreateAnnouncementDeliveriesJob.perform_later(id, batch)
    end
  end

  # Create delivery records for all parents of targeted students
  # Called by the background job with an optional subset of parent_ids
  def create_deliveries!(parent_ids = nil)
    parent_ids ||= collect_target_parent_ids.uniq
    return if parent_ids.empty?

    bulk_insert_deliveries(parent_ids)
  end

  private
    def collect_target_parent_ids
      announcement_targets.includes(target: :students).flat_map do |target|
        resolve_parent_ids(target.target)
      end
    end

    def resolve_parent_ids(target_entity)
      case target_entity
      when School, Klass
        target_entity.students.flat_map(&:parent_ids)
      when Student
        target_entity.parent_ids
      else
        []
      end
    end

    def bulk_insert_deliveries(parent_ids)
      delivery_records = build_delivery_records(parent_ids)

      delivery_records.each_slice(1000) do |batch|
        # Use unique_by to skip duplicates silently (database has unique index on [school_announcement_id, parent_id])
        AnnouncementDelivery.insert_all(batch, unique_by: [ :school_announcement_id, :parent_id ])
      end
    end

    def build_delivery_records(parent_ids)
      timestamp = Time.current

      parent_ids.map { |parent_id| { parent_id: parent_id, school_announcement_id: id,
                                     created_at: timestamp, updated_at: timestamp } }
    end
end
