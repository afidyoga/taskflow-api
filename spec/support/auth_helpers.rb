module AuthHelpers
  def auth_headers(user)
    token = generate_token_for(user)
    {
      "Authorization" => "Bearer #{token}",
      "Content-Type"  => "application/json",
      "Accept"        => "application/json"
    }
  end

  def generate_token_for(user)
    Warden::JWTAuth::UserEncoder.new.call(user, :user, nil).first
  end

  def json_response
    JSON.parse(response.body)
  end

  def json_data
    json_response["data"]
  end

  def json_errors
    json_response.dig("error", "details")
  end
end
