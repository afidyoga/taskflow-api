require "rails_helper"

RSpec.describe "Api::V1::Tasks", type: :request do
  let(:owner)   { create(:user) }
  let(:member)  { create(:user) }
  let(:project) { create(:project, owner: owner) }
  let(:headers) { auth_headers(owner) }

  before { project.add_member(member, role: :contributor) }

  describe "GET /api/v1/projects/:project_id/tasks" do
    before { create_list(:task, 5, project: project, creator: owner) }

    it "returns all root tasks for the project" do
      get "/api/v1/projects/#{project.id}/tasks", headers: headers
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(5)
    end

    it "filters by status" do
      create(:task, :done, project: project, creator: owner)
      get "/api/v1/projects/#{project.id}/tasks", params: { status: "done" }, headers: headers
      json = JSON.parse(response.body)
      expect(json["data"]).to all(include("status" => "done"))
    end

    it "filters by priority" do
      create(:task, :urgent, project: project, creator: owner)
      get "/api/v1/projects/#{project.id}/tasks", params: { priority: "urgent" }, headers: headers
      json = JSON.parse(response.body)
      expect(json["data"]).to all(include("priority" => "urgent"))
    end

    it "filters overdue tasks" do
      create(:task, :overdue, project: project, creator: owner)
      get "/api/v1/projects/#{project.id}/tasks", params: { overdue: true }, headers: headers
      json = JSON.parse(response.body)
      expect(json["data"].length).to be >= 1
    end

    context "when not a project member" do
      let(:outsider) { create(:user) }

      it "returns 403" do
        get "/api/v1/projects/#{project.id}/tasks", headers: auth_headers(outsider)
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "POST /api/v1/projects/:project_id/tasks" do
    let(:valid_params) do
      {
        task: {
          title: "Implement user authentication",
          description: "JWT-based auth with refresh tokens",
          priority: "high",
          due_date: 5.days.from_now,
          estimated_hours: 4
        }
      }
    end

    context "with valid params" do
      it "creates a new task" do
        expect {
          post "/api/v1/projects/#{project.id}/tasks",
               params: valid_params.to_json,
               headers: headers.merge("Content-Type" => "application/json")
        }.to change(Task, :count).by(1)
        expect(response).to have_http_status(:created)
      end

      it "sets creator correctly" do
        post "/api/v1/projects/#{project.id}/tasks",
             params: valid_params.to_json,
             headers: headers.merge("Content-Type" => "application/json")
        json = JSON.parse(response.body)
        expect(json["data"]["creator"]["id"]).to eq(owner.id)
      end

      it "can assign to project member" do
        post "/api/v1/projects/#{project.id}/tasks",
             params: valid_params.merge(task: valid_params[:task].merge(assignee_id: member.id)).to_json,
             headers: headers.merge("Content-Type" => "application/json")
        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["data"]["assignee"]["id"]).to eq(member.id)
      end
    end

    context "with invalid params" do
      it "returns 422 for short title" do
        post "/api/v1/projects/#{project.id}/tasks",
             params: { task: { title: "Hi" } }.to_json,
             headers: headers.merge("Content-Type" => "application/json")
        expect(response).to have_http_status(:unprocessable_entity)
      end

      it "returns 422 when assigning non-member" do
        outsider = create(:user)
        post "/api/v1/projects/#{project.id}/tasks",
             params: valid_params.merge(task: valid_params[:task].merge(assignee_id: outsider.id)).to_json,
             headers: headers.merge("Content-Type" => "application/json")
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "PATCH /api/v1/projects/:project_id/tasks/:id/move" do
    let(:task) { create(:task, project: project, creator: owner, status: :todo) }

    it "moves task to new status" do
      patch "/api/v1/projects/#{project.id}/tasks/#{task.id}/move",
            params: { status: "in_progress" }.to_json,
            headers: headers.merge("Content-Type" => "application/json")
      expect(response).to have_http_status(:ok)
      expect(task.reload.in_progress?).to be true
    end
  end

  describe "Task with subtasks" do
    let(:parent_task) { create(:task, :with_subtasks, project: project, creator: owner) }

    it "returns subtasks nested inside parent" do
      get "/api/v1/projects/#{project.id}/tasks/#{parent_task.id}", headers: headers
      json = JSON.parse(response.body)
      expect(json["data"]["subtasks"].length).to eq(3)
    end

    it "calculates completion percentage from subtasks" do
      parent_task.subtasks.first.update!(status: :done, completed_at: Time.current)
      get "/api/v1/projects/#{project.id}/tasks/#{parent_task.id}", headers: headers
      json = JSON.parse(response.body)
      expect(json["data"]["completion_percentage"]).to be > 0
    end
  end
end
