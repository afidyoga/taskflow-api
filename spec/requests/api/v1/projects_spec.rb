require "rails_helper"

RSpec.describe "Api::V1::Projects", type: :request do
  let(:user)    { create(:user) }
  let(:headers) { auth_headers(user) }

  describe "GET /api/v1/projects" do
    context "when authenticated" do
      before do
        create_list(:project, 3, owner: user)
        create(:project, :public)
      end

      it "returns all visible projects" do
        get "/api/v1/projects", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["data"].length).to be >= 3
      end

      it "includes pagination meta" do
        get "/api/v1/projects", headers: headers
        json = JSON.parse(response.body)
        expect(json["meta"]["pagination"]).to include("count", "page", "items")
      end

      it "filters by status" do
        create(:project, :archived, owner: user)
        get "/api/v1/projects", params: { status: "archived" }, headers: headers
        json = JSON.parse(response.body)
        expect(json["data"]).to all(include("status" => "archived"))
      end

      it "filters overdue projects" do
        create(:project, :overdue, owner: user)
        get "/api/v1/projects", params: { overdue: true }, headers: headers
        json = JSON.parse(response.body)
        expect(json["data"].length).to be >= 1
      end
    end

    context "when not authenticated" do
      it "returns 401" do
        get "/api/v1/projects"
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET /api/v1/projects/:id" do
    let(:project) { create(:project, owner: user) }

    context "when project exists and user is member" do
      it "returns project details" do
        get "/api/v1/projects/#{project.id}", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["data"]["id"]).to eq(project.id)
        expect(json["data"]).to include("name", "status", "completion_percentage")
      end
    end

    context "when project does not exist" do
      it "returns 404" do
        get "/api/v1/projects/999999", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when user is not a member" do
      let(:other_project) { create(:project) }

      it "returns 403" do
        get "/api/v1/projects/#{other_project.id}", headers: headers
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "POST /api/v1/projects" do
    let(:valid_params) do
      {
        project: {
          name: "My Awesome Project",
          description: "A project for testing",
          visibility: "private",
          color: "#FF5733",
          due_date: 30.days.from_now
        }
      }
    end

    context "with valid params" do
      it "creates a new project" do
        expect {
          post "/api/v1/projects", params: valid_params.to_json, headers: headers.merge("Content-Type" => "application/json")
        }.to change(Project, :count).by(1)
        expect(response).to have_http_status(:created)
      end

      it "sets the current user as owner" do
        post "/api/v1/projects", params: valid_params.to_json, headers: headers.merge("Content-Type" => "application/json")
        json = JSON.parse(response.body)
        expect(json["data"]["owner"]["id"]).to eq(user.id)
      end

      it "creates a default membership for the owner" do
        post "/api/v1/projects", params: valid_params.to_json, headers: headers.merge("Content-Type" => "application/json")
        project = Project.last
        expect(project.memberships.exists?(user: user, role: :owner)).to be true
      end
    end

    context "with invalid params" do
      it "returns 422 for missing name" do
        post "/api/v1/projects",
             params: { project: { description: "No name" } }.to_json,
             headers: headers.merge("Content-Type" => "application/json")
        expect(response).to have_http_status(:unprocessable_entity)
        json = JSON.parse(response.body)
        expect(json["error"]["code"]).to eq("PROJECT_CREATE_FAILED")
      end

      it "returns 422 for invalid color format" do
        post "/api/v1/projects",
             params: { project: { name: "Test", color: "not-a-color" } }.to_json,
             headers: headers.merge("Content-Type" => "application/json")
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "PATCH /api/v1/projects/:id" do
    let(:project) { create(:project, owner: user) }

    context "when user is owner" do
      it "updates the project" do
        patch "/api/v1/projects/#{project.id}",
              params: { project: { name: "Updated Name" } }.to_json,
              headers: headers.merge("Content-Type" => "application/json")
        expect(response).to have_http_status(:ok)
        expect(project.reload.name).to eq("Updated Name")
      end
    end

    context "when user is not owner or admin" do
      let(:other_user) { create(:user) }
      let(:other_headers) { auth_headers(other_user) }

      before { project.add_member(other_user, role: :contributor) }

      it "returns 403" do
        patch "/api/v1/projects/#{project.id}",
              params: { project: { name: "Hack attempt" } }.to_json,
              headers: other_headers.merge("Content-Type" => "application/json")
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "DELETE /api/v1/projects/:id" do
    let!(:project) { create(:project, owner: user) }

    context "when user is owner" do
      it "deletes the project" do
        expect {
          delete "/api/v1/projects/#{project.id}", headers: headers
        }.to change(Project, :count).by(-1)
        expect(response).to have_http_status(:ok)
      end
    end

    context "when user is not owner" do
      let(:other_user)    { create(:user) }
      let(:other_headers) { auth_headers(other_user) }

      before { project.add_member(other_user) }

      it "returns 403" do
        delete "/api/v1/projects/#{project.id}", headers: other_headers
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "PATCH /api/v1/projects/:id/archive" do
    let(:project) { create(:project, owner: user) }

    it "archives the project" do
      patch "/api/v1/projects/#{project.id}/archive", headers: headers
      expect(response).to have_http_status(:ok)
      expect(project.reload.archived?).to be true
    end
  end
end
