module Auth
  class LoginService
    include Interactor

    def call
      user = User.find_by(email: context.email&.downcase)

      unless user&.valid_password?(context.password)
        context.fail!(error: "Invalid email or password")
      end

      token = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil).first
      context.user = user
      context.token = token
      context.expires_at = 24.hours.from_now.iso8601
    end
  end
end
