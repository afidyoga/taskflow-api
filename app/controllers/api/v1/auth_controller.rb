module Api
  module V1
    class AuthController < BaseController
      skip_before_action :authenticate_user!, only: [:login, :register, :refresh]

      # POST /api/v1/auth/login
      def login
        result = Auth::LoginService.call(
          email: params.dig(:user, :email),
          password: params.dig(:user, :password)
        )

        if result.success?
          render_success(
            data: {
              user: UserSerializer.render_as_json(result.user, view: :me),
              token: result.token,
              expires_at: result.expires_at
            },
            status: :ok
          )
        else
          render_error(status: :unauthorized, code: "INVALID_CREDENTIALS", message: result.error)
        end
      end

      # POST /api/v1/auth/register
      def register
        result = Auth::RegisterService.call(
          params: register_params
        )

        if result.success?
          render_success(
            data: {
              user: UserSerializer.render_as_json(result.user, view: :me),
              token: result.token
            },
            status: :created
          )
        else
          render_error(status: :unprocessable_entity, code: "REGISTRATION_FAILED", message: result.error, errors: result.errors)
        end
      end

      # DELETE /api/v1/auth/logout
      def logout
        current_user.update!(jti: SecureRandom.uuid)
        render json: { message: "Successfully logged out" }, status: :ok
      end

      # GET /api/v1/auth/me
      def me
        render_success(data: UserSerializer.render_as_json(current_user, view: :me))
      end

      # PATCH /api/v1/auth/me
      def update_me
        result = Users::UpdateProfileService.call(
          user: current_user,
          params: profile_params
        )

        if result.success?
          render_success(data: UserSerializer.render_as_json(result.user, view: :me))
        else
          render_error(status: :unprocessable_entity, code: "PROFILE_UPDATE_FAILED", message: result.error)
        end
      end

      # POST /api/v1/auth/change_password
      def change_password
        result = Auth::ChangePasswordService.call(
          user: current_user,
          current_password: params.dig(:user, :current_password),
          new_password: params.dig(:user, :new_password)
        )

        if result.success?
          render json: { message: "Password changed successfully" }, status: :ok
        else
          render_error(status: :unprocessable_entity, code: "PASSWORD_CHANGE_FAILED", message: result.error)
        end
      end

      private

      def register_params
        params.require(:user).permit(:email, :password, :first_name, :last_name, :time_zone)
      end

      def profile_params
        params.require(:user).permit(:first_name, :last_name, :avatar_url, :time_zone, settings: {})
      end
    end
  end
end
