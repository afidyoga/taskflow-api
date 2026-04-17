module Api
  module V1
    class ProjectsController < BaseController
      before_action :set_project, only: [:show, :update, :destroy, :archive, :members]
      after_action :verify_authorized, except: [:index, :create]

      # GET /api/v1/projects
      def index
        projects = policy_scope(Project)
                     .includes(:owner, :memberships, :tasks)
                     .then { |scope| apply_filters(scope) }
                     .then { |scope| apply_sorting(scope) }

        render_collection(projects, serializer: ProjectSerializer, view: :extended)
      end

      # GET /api/v1/projects/:id
      def show
        authorize @project
        render_success(data: ProjectSerializer.render_as_json(@project, view: :full))
      end

      # POST /api/v1/projects
      def create
        result = Projects::CreateService.call(
          user: current_user,
          params: project_params
        )

        if result.success?
          render_success(data: ProjectSerializer.render_as_json(result.project, view: :full), status: :created)
        else
          render_error(status: :unprocessable_entity, code: "PROJECT_CREATE_FAILED", message: result.error, errors: result.errors)
        end
      end

      # PATCH /api/v1/projects/:id
      def update
        authorize @project
        result = Projects::UpdateService.call(
          project: @project,
          user: current_user,
          params: project_params
        )

        if result.success?
          render_success(data: ProjectSerializer.render_as_json(result.project, view: :full))
        else
          render_error(status: :unprocessable_entity, code: "PROJECT_UPDATE_FAILED", message: result.error)
        end
      end

      # DELETE /api/v1/projects/:id
      def destroy
        authorize @project
        @project.destroy!
        render json: { message: "Project deleted successfully" }, status: :ok
      end

      # PATCH /api/v1/projects/:id/archive
      def archive
        authorize @project, :update?
        @project.archived!
        render_success(data: ProjectSerializer.render_as_json(@project))
      end

      # GET /api/v1/projects/:id/members
      def members
        authorize @project, :show?
        render_success(data: UserSerializer.render_as_json(@project.members))
      end

      private

      def set_project
        @project = Project.find(params[:id])
      end

      def project_params
        params.require(:project).permit(
          :name, :description, :status, :visibility,
          :color, :due_date
        )
      end

      def apply_filters(scope)
        scope = scope.where(status: params[:status]) if params[:status].present?
        scope = scope.where(visibility: params[:visibility]) if params[:visibility].present?
        scope = scope.overdue if params[:overdue].present?
        scope
      end

      def apply_sorting(scope)
        allowed_columns = %w[name created_at updated_at due_date]
        column = allowed_columns.include?(params[:sort]) ? params[:sort] : "created_at"
        direction = params[:direction] == "asc" ? :asc : :desc
        scope.order(column => direction)
      end
    end
  end
end
