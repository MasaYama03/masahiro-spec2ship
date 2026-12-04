# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/tenant-fail-closed.md
RSpec.describe 'Candidate ends a session by invite token', type: :request do
  let(:org) { create_org('org-a') }
  let(:data) { create_dataset(org) }
  let(:session) { data.session.tap { |s| s.update_columns(status: 'active', started_at: 1.minute.ago, ended_at: nil, end_reason: nil) } }

  it 'ends the session without any organisation in the request' do
    post "/api/v1/sessions/#{session.invite_token}/audio_complete"

    expect(response).to have_http_status(:ok)
    expect(Session.unscoped.find(session.id)).to be_ended
  end

  it 'answers 404 for an unknown token' do
    post '/api/v1/sessions/not-a-token/audio_complete'

    expect(response).to have_http_status(:not_found)
  end
end
