# == Schema Information
#
# Table name: projects
#
#  id          :bigint           not null, primary key
#  name        :string           not null
#  description :text
#  status      :integer          default("active")
#  visibility  :integer          default("private")
#  color       :string           default("#6366f1")
#  owner_id    :bigint           not null
#  due_date    :date
#  metadata    :jsonb            default({})
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_projects_on_owner_id  (owner_id)
#  index_projects_on_status    (status)
#

class Project < ApplicationRecord
  belongs_to :owner, class_name: "User"

  # Associations
  has_many :memberships, dependent: :destroy
  has_many :members, through: :memberships, source: :user
  has_many :tasks, dependent: :destroy
  has_many :activity_logs, dependent: :destroy
  has_one :project_stat, dependent: :destroy

  enum :status, { active: 0, archived: 1, completed: 2, on_hold: 3 }
  enum :visibility, { private: 0, public: 1, team: 2 }

  # Validations
  validates :name, presence: true, length: { minimum: 3, maximum: 100 }
  validates :color, format: { with: /\A#[0-9A-Fa-f]{6}\z/, message: "must be a valid hex color" }
  validates :owner, presence: true

  # Callbacks
  after_create :create_default_membership
  after_create :initialize_project_stats
  after_update :broadcast_update, if: :saved_change_to_status?

  # Scopes
  scope :visible_to, ->(user) {
    left_joins(:memberships)
      .where("projects.visibility = ? OR memberships.user_id = ? OR projects.owner_id = ?", 1, user.id, user.id)
      .distinct
  }
  scope :overdue, -> { where("due_date < ? AND status = ?", Date.current, statuses[:active]) }
  scope :due_soon, -> { where("due_date BETWEEN ? AND ?", Date.current, 7.days.from_now) }
  scope :with_task_counts, -> { includes(:tasks).select("projects.*, COUNT(tasks.id) as tasks_count").group("projects.id") }

  # Public Interface
  def completion_percentage
    return 0 if tasks.none?

    completed = tasks.done.count
    ((completed.to_f / tasks.count) * 100).round(2)
  end

  def overdue?
    due_date.present? && due_date < Date.current && active?
  end

  def member?(user)
    owner == user || memberships.exists?(user: user)
  end

  def add_member(user, role: :contributor)
    return false if member?(user)

    memberships.create!(user: user, role: role)
  end

  def remove_member(user)
    return false if owner == user

    memberships.find_by(user: user)&.destroy
  end

  private

  def create_default_membership
    memberships.create!(user: owner, role: :owner)
  end

  def initialize_project_stats
    create_project_stat!
  end

  def broadcast_update
    ActionCable.server.broadcast("project_#{id}", { event: "status_changed", status: status })
  end
end
