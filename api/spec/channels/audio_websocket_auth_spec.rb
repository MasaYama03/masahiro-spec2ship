# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/audio-socket-access.md
# Only the connection check is covered here: it runs without a real model or
# real audio. The streaming itself is not tested.
RSpec.describe AudioWebSocketMiddleware do
  let(:middleware) { described_class.new(->(_env) { [200, {}, ['ok']] }) }
  let(:org_a) { create_org('org-a') }
  let(:org_b) { create_org('org-b') }
  let(:data_b) { create_dataset(org_b) }
  let(:live_session) { data_b.session.tap { |s| s.update_columns(status: 'active', started_at: 1.minute.ago, ended_at: nil, end_reason: nil) } }

  def check(session_id, query: '', headers: {})
    env = Rack::MockRequest.env_for("/ws/audio/#{session_id}#{query}", headers)
    middleware.send(:authenticate_and_load, env, session_id.to_s)
  end

  it 'lets a candidate in with the invite token of the session in the URL (control)' do
    session, error = check(live_session.id, query: "?token=#{live_session.invite_token}")

    expect(error).to be_nil
    expect(session.id).to eq(live_session.id)
  end

  it 'lets an assessor of the owning organisation in with a signed token' do
    token = JsonWebToken.encode({ user_id: 1, role: 'admin', scheme: org_b.scheme })

    session, error = check(live_session.id, headers: { 'HTTP_AUTHORIZATION' => "Bearer #{token}" })

    expect(error).to be_nil
    expect(session.id).to eq(live_session.id)
  end

  it 'refuses an assessor of another organisation' do
    token = JsonWebToken.encode({ user_id: 1, role: 'admin', scheme: org_a.scheme })

    session, error = check(live_session.id, headers: { 'HTTP_AUTHORIZATION' => "Bearer #{token}" })

    expect(session).to be_nil
    expect(error).to eq('Session not found')
  end

  it 'refuses an invite token used against a different session id' do
    other = create_dataset(org_b).session
    _session, error = check(other.id, query: "?token=#{live_session.invite_token}")

    expect(error).to eq('Session ID mismatch')
  end

  it 'refuses a session that has ended' do
    live_session.update_columns(status: 'ended')
    _session, error = check(live_session.id, query: "?token=#{live_session.invite_token}")

    expect(error).to eq('Session has ended')
  end

  it 'refuses an unknown token and a request with no credentials' do
    expect(check(live_session.id, query: '?token=nope').last).to eq('Session not found')
    expect(check(live_session.id).last).to eq('Missing authorization')
  end

  it 'refuses a forged assessor token' do
    forged = JWT.encode({ user_id: 1, role: 'admin', scheme: org_b.scheme }, 'not-the-secret', 'HS256')

    _session, error = check(live_session.id, headers: { 'HTTP_AUTHORIZATION' => "Bearer #{forged}" })

    expect(error).to start_with('Authentication failed')
  end
end
