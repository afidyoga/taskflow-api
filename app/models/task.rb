# == Schema Information
#
# Table name: tasks
#
#  id           :bigint           not null, primary key
#  title        :string           not null
#  description  :text
#  status       :integer          default("todo")
#  priority     :integer          default("medium")
#  project_id   :bigint           not null
#  creator_id   :bigint           not null
#  assignee_id  :bigint
#  due_date     :datetime
#  position     :integer
#  tags         :string[]         default([])
#  attachments  :jsonb            default([])
#  estimated_hours :decimal(5,2)
#  actual_hours :decimal(5,2)
#  parent_id    :bigint
#  completed_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_tasks_on_assignee_id  (assignee_id)
#  index_tasks_on_project_id   (project_id)
#  index_tasks_on_status       (status)
#  index_tasks_on_tags         (tags) USING gin
#

class Task < ApplicationRecord
  belongs_to :project
  belongs_to :creator, class_name: "User"
  belongs_to :assignee, class_name: "User", optional: true
  belongs_to :parent, class_name: "Task", optional: true
  has_many :subtasks, class_name: "Task", foreign_key: :parent_id, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :time_entries, dependent: :destroy
  has_many :activity_logs, as: :trackable, dependent: :destroy

  enum :status, { todo: 0, in_progress: 1, in_review: 2, done: 3, cancelled: 4 }
  enum :priority, { low: 0, medium: 1, high: 2, urgent: 3 }

  # Validations
  validates :title, presence: true, length: { minimum: 3, maximum: 255 }
  validates :project, presence: true
  validates :creator, presence: true
  validate :assignee_is_project_member, if: :assignee_id?
  validate :due_date_is_future, on: :create

  # Callbacks
  before_save :set_position, if: :new_record?
  before_save :track_completion, if: :will_save_change_to_status?
  after_create :notify_assignee
  after_update :log_activity

  # Scopes
  scope :root_tasks, -> { where(parent_id: nil) }
  scope :overdue, -> { where("due_date < ? AND status NOT IN (?)", Time.current, [statuses[:done], statuses[:cancelled]]) }
  scope :assigned_to, ->(user) { where(assignee: user) }
  scope :by_priority, -> { order(priority: :desc) }
  scope :by_position, -> { order(:position) }
  scope :with_tag, ->(tag) { where("? = ANY(tags)", tag) }

  # Ransack
  ransackable_attributes = %w[title status priority due_date created_at assignee_id]

  def overdue?
    due_date.present? && due_date < Time.current && !done? && !cancelled?
  end

  def completion_percentage
    return 100 if done?
    return 0 if subtasks.none?

    completed = subtasks.done.count
    ((completed.to_f / subtasks.count) * 100).round(2)
  end

  def time_tracked
    time_entries.sum(:duration_minutes)
  end

  def add_tag(tag)
    update!(tags: (tags + [tag.downcase]).uniq)
  end

  def remove_tag(tag)
    update!(tags: tags - [tag.downcase])
  end

  private

  def set_position
    max_position = project.tasks.maximum(:position) || 0
    self.position = max_position + 1
  end

  def track_completion
    if status_in_database != "done" && status == "done"
      self.completed_at = Time.current
    elsif status != "done"
      self.completed_at = nil
    end
  end

  def notify_assignee
    return unless assignee && assignee != creator

    Notifications::TaskAssignedNotification.with(task: self, assigner: creator)
                                           .deliver_later(assignee)
  end

  def log_activity
    changed_attrs = saved_changes.except("updated_at")
    return if changed_attrs.empty?

    ActivityLogs::CreateService.call(
      trackable: self,
      actor: Current.user,
      action: "updated",
      metadata: { changes: changed_attrs }
    )
  end

  def assignee_is_project_member
    return if project.member?(assignee)

    errors.add(:assignee, "must be a member of the project")
  end

  def due_date_is_future
    return unless due_date.present? && due_date < Time.current

    errors.add(:due_date, "must be in the future")
  end
end
