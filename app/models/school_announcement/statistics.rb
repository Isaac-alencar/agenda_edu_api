module SchoolAnnouncement::Statistics
  extend ActiveSupport::Concern

  # Returns statistics about announcement delivery and read status
  def delivery_statistics
    counts = delivery_counts

    {
      total_recipients: counts[:total],
      read_count: counts[:read],
      unread_count: counts[:unread],
      read_percentage: calculate_read_percentage(counts[:read], counts[:total])
    }
  end

  private
    # Fetches all delivery counts in a single optimized SQL query
    # Using native SQL aggregations to bring results efficiently
    def delivery_counts
      result = AnnouncementDelivery
        .unscoped
        .where(school_announcement_id: id)
        .select(
          "COUNT(*) as total",
          "COUNT(CASE WHEN read_at IS NOT NULL THEN 1 END) as read_count",
          "COUNT(CASE WHEN read_at IS NULL THEN 1 END) as unread_count"
        ).take  # Use take instead of first to avoid ORDER BY clause

      {
        total: result.total.to_i,
        read: result.read_count.to_i,
        unread: result.unread_count.to_i
      }
    end

    # Calculates the percentage of read deliveries
    def calculate_read_percentage(read_count, total_count)
      return 0.0 if total_count.zero?

      (read_count.to_f / total_count * 100).round(2)
    end
end
