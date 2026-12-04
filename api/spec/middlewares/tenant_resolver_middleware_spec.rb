# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/tenant-fail-closed.md
RSpec.describe TenantResolverMiddleware do
  let(:seen) { {} }
  let(:app) do
    lambda do |_env|
      seen[:has_key] = RequestStore.store.key?(:tenant_id)
      seen[:tenant_id] = RequestStore.store[:tenant_id]
      [200, {}, ['ok']]
    end
  end

  def call_with(headers = {})
    env = Rack::MockRequest.env_for('/api/v1/anything', headers)
    described_class.new(app).call(env)
  end

  after { RequestStore.clear! }

  it 'sets the tenant for a request whose organisation is resolved (control)' do
    org = create_org('org-a')

    call_with('HTTP_X_TENANT_SCHEME' => org.scheme)

    expect(seen[:tenant_id]).to eq(org.id)
  end

  it 'still sets a tenant context, matching nothing, when no organisation is resolved' do
    call_with

    expect(seen[:has_key]).to be(true)
    expect(seen[:tenant_id]).to be_nil
  end

  it 'makes scoped queries return nothing in that context' do
    data = create_dataset(create_org('org-a'))
    rows = nil
    probe = lambda do |_env|
      rows = Assessment.where(id: data.assessment.id).to_a
      [200, {}, ['ok']]
    end

    described_class.new(probe).call(Rack::MockRequest.env_for('/api/v1/anything'))

    expect(rows).to be_empty
  end
end
