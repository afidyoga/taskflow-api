# spec/support/shared_examples.rb
RSpec.shared_examples "requires authentication" do
  it "returns 401 when not authenticated" do
    subject
    expect(response).to have_http_status(:unauthorized)
  end
end

RSpec.shared_examples "returns paginated response" do
  it "includes pagination metadata" do
    subject
    json = JSON.parse(response.body)
    expect(json["meta"]).to include("pagination")
    expect(json["meta"]["pagination"]).to include("count", "page", "items")
  end
end

RSpec.shared_examples "returns not found" do
  it "returns 404" do
    subject
    expect(response).to have_http_status(:not_found)
  end
end
