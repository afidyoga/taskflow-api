require "rails_helper"

RSpec.describe "Api::V1::Auth", type: :request do
  describe "POST /api/v1/auth/register" do
    let(:valid_params) do
      {
        user: {
          email: "john.doe@example.com",
          password: "SecurePass123!",
          first_name: "John",
          last_name: "Doe",
          time_zone: "Asia/Jakarta"
        }
      }
    end

    context "with valid params" do
      it "creates a new user and returns JWT token" do
        expect {
          post "/api/v1/auth/register",
               params: valid_params.to_json,
               headers: { "Content-Type" => "application/json" }
        }.to change(User, :count).by(1)

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["data"]).to include("token", "user")
        expect(json["data"]["user"]["email"]).to eq("john.doe@example.com")
      end
    end

    context "with duplicate email" do
      before { create(:user, email: "john.doe@example.com") }

      it "returns 422" do
        post "/api/v1/auth/register",
             params: valid_params.to_json,
             headers: { "Content-Type" => "application/json" }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "POST /api/v1/auth/login" do
    let!(:user) { create(:user, email: "test@example.com", password: "Password123!") }

    context "with correct credentials" do
      it "returns JWT token and user data" do
        post "/api/v1/auth/login",
             params: { user: { email: "test@example.com", password: "Password123!" } }.to_json,
             headers: { "Content-Type" => "application/json" }

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["data"]["token"]).to be_present
        expect(json["data"]["expires_at"]).to be_present
      end
    end

    context "with wrong password" do
      it "returns 401" do
        post "/api/v1/auth/login",
             params: { user: { email: "test@example.com", password: "WrongPassword" } }.to_json,
             headers: { "Content-Type" => "application/json" }
        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json["error"]["code"]).to eq("INVALID_CREDENTIALS")
      end
    end

    context "with non-existent email" do
      it "returns 401 without leaking user existence" do
        post "/api/v1/auth/login",
             params: { user: { email: "ghost@example.com", password: "Password123!" } }.to_json,
             headers: { "Content-Type" => "application/json" }
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET /api/v1/auth/me" do
    let(:user)    { create(:user) }
    let(:headers) { auth_headers(user) }

    it "returns current user data" do
      get "/api/v1/auth/me", headers: headers
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["data"]["id"]).to eq(user.id)
      expect(json["data"]).to include("email", "first_name", "last_name", "settings")
    end

    it "returns 401 without token" do
      get "/api/v1/auth/me"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "DELETE /api/v1/auth/logout" do
    let(:user)    { create(:user) }
    let(:headers) { auth_headers(user) }

    it "invalidates the JWT token" do
      delete "/api/v1/auth/logout", headers: headers
      expect(response).to have_http_status(:ok)

      # Using old token should now fail
      get "/api/v1/auth/me", headers: headers
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
