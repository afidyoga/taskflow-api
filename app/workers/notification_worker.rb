class NotificationWorker
  include Sidekiq::Job

  sidekiq_options queue: "notifications", retry: 3

  def perform(notification_id)
    notification = Notification.find(notification_id)
    NotificationMailer.notify(notification).deliver_now
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.warn("Notification #{notification_id} not found: #{e.message}")
  end
end

class ProjectStatsWorker
  include Sidekiq::Job

  sidekiq_options queue: "default", retry: 5

  def perform(project_id)
    project = Project.find(project_id)
    Projects::RefreshStatsService.call(project: project)
  end
end

class CleanupExpiredTokensWorker
  include Sidekiq::Job

  sidekiq_options queue: "maintenance", retry: 2

  def perform
    # Clean up expired JWT tokens from allowlist (if using allowlist strategy)
    Rails.logger.info("Cleaning up expired tokens at #{Time.current}")
    # Implementation depends on JWT strategy used
  end
end

class TaskDeadlineReminderWorker
  include Sidekiq::Job

  sidekiq_options queue: "notifications"

  def perform
    tasks = Task.where(status: [:todo, :in_progress, :in_review])
                .where(due_date: 1.day.from_now.beginning_of_day..1.day.from_now.end_of_day)
                .includes(:assignee, :project)

    tasks.each do |task|
      next unless task.assignee

      Notifications::TaskDeadlineReminderNotification
        .with(task: task)
        .deliver_later(task.assignee)
    end

    Rails.logger.info("Sent #{tasks.count} task deadline reminders")
  end
end
