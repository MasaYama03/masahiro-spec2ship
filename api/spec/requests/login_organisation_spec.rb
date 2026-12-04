# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/login-organisation.md
RSpec.describe 'Login organisation', type: :request do
  let(:org_a) { create_org('org-a') }
  let(:org_b) { create_org('org-b') }
  let(:password) { 'a-test-password-1' }

  # Login is rate limited per address in Redis; start each example with a clean count.
  before { Rack::Attack.reset! }

  def make_user(tenant)
    User.create!(email: "admin-#{SecureRandom.hex(3)}@example.test", password: password, role: 'admin', tenant_id: tenant&.id)
  end

  def login(user, scheme: nil)
    headers = scheme ? { 'X-Tenant-Scheme' => scheme } : {}
    post '/api/v1/auth/login', params: { email: user.email, password: password }, headers: headers
  end

  def scheme_in_token
    JsonWebToken.decode(JSON.parse(response.body)['token'])[:scheme]
  end

  it 'issues a token for the user\'s own organisation when they send its scheme (control)' do
    org_b
    login(make_user(org_a), scheme: org_a.scheme)

    expect(response).to have_http_status(:ok)
    expect(scheme_in_token).to eq(org_a.scheme)
  end

  it 'ignores another organisation\'s scheme sent by the client' do
    login(make_user(org_a), scheme: org_b.scheme)

    expect(scheme_in_token).to eq(org_a.scheme)
  end

  it 'refuses a user who belongs to no organisation' do
    login(make_user(nil))

    expect(response).to have_http_status(:unauthorized)
  end
end
