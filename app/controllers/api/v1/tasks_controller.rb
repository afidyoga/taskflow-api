module Api
  module V1
    class TasksController < BaseController
      before_action :set_project
      before_action :set_task, only: [:show, :update, :destroy, :move, :assign]
      after_action :verify_authorized

      # GET /api/v1/projects/:project_id/tasks
      def index
        authorize Task, :index?
        tasks = @project.tasks
                        .includes(:creator, :assignee, :subtasks)
                        .root_tasks
                        .then { |scope| filter_tasks(scope) }
                        .by_position

        render_collection(tasks, serializer: TaskSerializer, view: :with_subtasks)
      end

      # GET /api/v1/projects/:project_id/tasks/:id
      def show
        authorize @task
        render_success(data: TaskSerializer.render_as_json(@task, view: :full))
      end

      # POST /api/v1/projects/:project_id/tasks
      def create
        authorize Task, :create?
        result = Tasks::CreateService.call(
          project: @project,
          creator: current_user,
          params: task_params
        )

        if result.success?
          render_success(data: TaskSerializer.render_as_json(result.task, view: :full), status: :created)
        else
          render_error(status: :unprocessable_entity, code: "TASK_CREATE_FAILED", message: result.error, errors: result.errors)
        end
      end

      # PATCH /api/v1/projects/:project_id/tasks/:id
      def update
        authorize @task
        result = Tasks::UpdateService.call(
          task: @task,
          actor: current_user,
          params: task_params
        )

        if result.success?
          render_success(data: TaskSerializer.render_as_json(result.task, view: :full))
        else
          render_error(status: :unprocessable_entity, code: "TASK_UPDATE_FAILED", message: result.error)
        end
      end

      # DELETE /api/v1/projects/:project_id/tasks/:id
      def destroy
        authorize @task
        @task.destroy!
        render json: { message: "Task deleted successfully" }, status: :ok
      end

      # PATCH /api/v1/projects/:project_id/tasks/:id/move
      def move
        authorize @task, :update?
        result = Tasks::MoveService.call(
          task: @task,
          new_status: params[:status],
          new_position: params[:position]
        )

        if result.success?
          render_success(data: TaskSerializer.render_as_json(result.task))
        else
          render_error(status: :unprocessable_entity, code: "TASK_MOVE_FAILED", message: result.error)
        end
      end

      # PATCH /api/v1/projects/:project_id/tasks/:id/assign
      def assign
        authorize @task, :update?
        assignee = @project.members.find(params[:assignee_id])
        @task.update!(assignee: assignee)
        render_success(data: TaskSerializer.render_as_json(@task))
      end

      private

      def set_project
        @project = current_user.projects.find(params[:project_id])
      end

      def set_task
        @task = @project.tasks.find(params[:id])
      end

      def task_params
        params.require(:task).permit(
          :title, :description, :status, :priority,
          :assignee_id, :due_date, :estimated_hours,
          :parent_id, tags: []
        )
      end

      def filter_tasks(scope)
        scope = scope.where(status: params[:status]) if params[:status].present?
        scope = scope.where(priority: params[:priority]) if params[:priority].present?
        scope = scope.assigned_to(current_user) if params[:mine].present?
        scope = scope.overdue if params[:overdue].present?
        scope = scope.with_tag(params[:tag]) if params[:tag].present?
        scope
      end
    end
  end
end
