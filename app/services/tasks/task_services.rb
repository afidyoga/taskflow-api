module Tasks
  class CreateService
    include Interactor

    def call
      validate_params!

      task = context.project.tasks.build(context.params)
      task.creator = context.creator

      unless task.save
        context.fail!(error: "Failed to create task", errors: task.errors.as_json)
      end

      context.task = task
    end

    private

    def validate_params!
      schema = Dry::Schema.Params do
        required(:title).filled(:string, min_size?: 3)
        optional(:description).maybe(:string)
        optional(:priority).filled(:string, included_in?: Task.priorities.keys)
        optional(:due_date).maybe(:date_time)
      end

      result = schema.call(context.params.to_h)
      if result.failure?
        context.fail!(error: "Invalid parameters", errors: result.errors.to_h)
      end
    end
  end

  class UpdateService
    include Interactor

    def call
      task = context.task
      unless task.update(context.params)
        context.fail!(error: "Failed to update task", errors: task.errors.as_json)
      end
      context.task = task
    end
  end

  class MoveService
    include Interactor

    def call
      task = context.task
      new_status = context.new_status
      new_position = context.new_position

      ActiveRecord::Base.transaction do
        task.update!(status: new_status) if new_status.present?
        reorder_tasks(task, new_position) if new_position.present?
      end

      context.task = task.reload
    rescue ActiveRecord::RecordInvalid => e
      context.fail!(error: e.message)
    end

    private

    def reorder_tasks(task, new_position)
      new_pos = new_position.to_i
      old_pos = task.position

      if new_pos > old_pos
        task.project.tasks.where("position > ? AND position <= ?", old_pos, new_pos)
                          .update_all("position = position - 1")
      else
        task.project.tasks.where("position >= ? AND position < ?", new_pos, old_pos)
                          .update_all("position = position + 1")
      end

      task.update_column(:position, new_pos)
    end
  end
end
