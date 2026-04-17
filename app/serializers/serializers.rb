class UserSerializer < Blueprinter::Base
  identifier :id

  view :normal do
    fields :email, :first_name, :last_name, :role, :created_at
    field(:full_name) { |user| user.full_name }
    field(:avatar_url) { |user| user.avatar_url_or_default }
  end

  view :me do
    include_view :normal
    fields :time_zone, :settings, :updated_at
    field(:projects_count) { |user| user.projects_count }
  end

  view :minimal do
    fields :email, :first_name, :last_name
    field(:full_name) { |user| user.full_name }
    field(:avatar_url) { |user| user.avatar_url_or_default }
  end
end

class ProjectSerializer < Blueprinter::Base
  identifier :id

  view :normal do
    fields :name, :description, :status, :visibility, :color, :due_date, :created_at, :updated_at
    field(:owner) { |project| UserSerializer.render_as_json(project.owner, view: :minimal) }
    field(:overdue?) { |project| project.overdue? }
    field(:completion_percentage) { |project| project.completion_percentage }
  end

  view :extended do
    include_view :normal
    field(:members_count) { |project| project.memberships.size }
    field(:tasks_count) { |project| project.tasks.size }
    field(:open_tasks_count) { |project| project.tasks.where.not(status: [:done, :cancelled]).count }
  end

  view :full do
    include_view :extended
    field(:members) { |project| UserSerializer.render_as_json(project.members.limit(10), view: :minimal) }
  end
end

class TaskSerializer < Blueprinter::Base
  identifier :id

  view :normal do
    fields :title, :description, :status, :priority, :due_date,
           :tags, :estimated_hours, :position, :completed_at, :created_at, :updated_at
    field(:creator) { |task| UserSerializer.render_as_json(task.creator, view: :minimal) }
    field(:assignee) { |task| task.assignee ? UserSerializer.render_as_json(task.assignee, view: :minimal) : nil }
    field(:overdue?) { |task| task.overdue? }
    field(:completion_percentage) { |task| task.completion_percentage }
    field(:subtasks_count) { |task| task.subtasks.size }
    field(:time_tracked_minutes) { |task| task.time_tracked }
  end

  view :with_subtasks do
    include_view :normal
    field(:subtasks) { |task| TaskSerializer.render_as_json(task.subtasks, view: :normal) }
  end

  view :full do
    include_view :with_subtasks
    field(:project) { |task| { id: task.project_id, name: task.project.name } }
    field(:attachments) { |task| task.attachments }
  end
end
