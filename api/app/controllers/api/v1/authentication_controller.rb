# frozen_string_literal: true

module Api
  module V1
    class AuthenticationController < ApiController
      skip_before_action :require_tenant!

      # POST /api/v1/auth/login
      def authenticate
        user = User.find_by(email: params[:email].to_s.downcase)

        return json_error('Invalid email or password', :unauthorized) unless user&.authenticate(params[:password])

        return json_error('Invalid email or password', :unauthorized) unless user.role == 'admin'

        scheme = organisation_scheme_for(user)
        return json_error('Invalid email or password', :unauthorized) unless scheme

        token = JsonWebToken.encode({ user_id: user.id, role: user.role, scheme: })

        json_response({ token:, user: { id: user.id, email: user.email, role: user.role } })
      end

      private

      # The organisation comes from the user's own record, never from a header
      # the client sends. A user without an organisation cannot log in.
      def organisation_scheme_for(user)
        return if user.tenant_id.blank?

        Organization.find_by(id: user.tenant_id)&.scheme
      end
    end
  end
end
