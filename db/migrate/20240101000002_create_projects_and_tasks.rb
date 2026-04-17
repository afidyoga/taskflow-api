class CreateProjects < ActiveRecord::Migration[7.1]
  def change
    create_table :projects do |t|
      t.string     :name,        null: false
      t.text       :description
      t.integer    :status,      default: 0,         null: false
      t.integer    :visibility,  default: 0,         null: false
      t.string     :color,       default: "#6366f1"
      t.references :owner,       null: false, foreign_key: { to_table: :users }
      t.date       :due_date
      t.jsonb      :metadata,    default: {}

      t.timestamps
    end

    add_index :projects, :status
    add_index :projects, :visibility
    add_index :projects, :due_date
    add_index :projects, :metadata, using: :gin
  end
end

class CreateMemberships < ActiveRecord::Migration[7.1]
  def change
    create_table :memberships do |t|
      t.references :user,    null: false, foreign_key: true
      t.references :project, null: false, foreign_key: true
      t.integer    :role,    default: 0, null: false

      t.timestamps
    end

    add_index :memberships, [:user_id, :project_id], unique: true
    add_index :memberships, :role
  end
end

class CreateTasks < ActiveRecord::Migration[7.1]
  def change
    create_table :tasks do |t|
      t.string     :title,           null: false
      t.text       :description
      t.integer    :status,          default: 0, null: false
      t.integer    :priority,        default: 1, null: false
      t.references :project,         null: false, foreign_key: true
      t.references :creator,         null: false, foreign_key: { to_table: :users }
      t.references :assignee,        foreign_key: { to_table: :users }
      t.datetime   :due_date
      t.integer    :position
      t.string     :tags,            array: true, default: []
      t.jsonb      :attachments,     default: []
      t.decimal    :estimated_hours, precision: 5, scale: 2
      t.decimal    :actual_hours,    precision: 5, scale: 2
      t.bigint     :parent_id
      t.datetime   :completed_at

      t.timestamps
    end

    add_index :tasks, :status
    add_index :tasks, :priority
    add_index :tasks, :parent_id
    add_index :tasks, :position
    add_index :tasks, :tags, using: :gin
    add_index :tasks, :due_date
    add_index :tasks, :completed_at

    add_foreign_key :tasks, :tasks, column: :parent_id
  end
end

class CreateComments < ActiveRecord::Migration[7.1]
  def change
    create_table :comments do |t|
      t.references :task,    null: false, foreign_key: true
      t.references :author,  null: false, foreign_key: { to_table: :users }
      t.text       :body,    null: false
      t.jsonb      :mentions, default: []

      t.timestamps
    end
  end
end

class CreateTimeEntries < ActiveRecord::Migration[7.1]
  def change
    create_table :time_entries do |t|
      t.references :task,    null: false, foreign_key: true
      t.references :user,    null: false, foreign_key: true
      t.integer    :duration_minutes, null: false
      t.text       :note
      t.date       :logged_on, default: -> { "CURRENT_DATE" }

      t.timestamps
    end

    add_index :time_entries, :logged_on
  end
end

class CreateActivityLogs < ActiveRecord::Migration[7.1]
  def change
    create_table :activity_logs do |t|
      t.references :actor,      null: false, foreign_key: { to_table: :users }
      t.references :trackable,  polymorphic: true, null: false
      t.references :project,    foreign_key: true
      t.string     :action,     null: false
      t.jsonb      :metadata,   default: {}

      t.datetime :created_at, null: false
    end

    add_index :activity_logs, :action
    add_index :activity_logs, :created_at
    add_index :activity_logs, :metadata, using: :gin
  end
end
