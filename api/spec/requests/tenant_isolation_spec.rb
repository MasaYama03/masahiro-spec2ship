# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/tenant-isolation.md
RSpec.describe 'Tenant isolation of portfolio data', type: :request do
  let(:org_a) { create_org('org-a') }
  let(:org_b) { create_org('org-b') }
  let!(:owned_by_b) { create_dataset(org_b) }

  describe 'the owning organisation (control)' do
    it 'can export its own portfolio' do
      get "/api/v1/portfolios/#{owned_by_b.portfolio.id}/export",
          params: { format: 'json' }, headers: assessor_headers(org_b)

      expect(response).to have_http_status(:ok)
    end

    it 'can override its own rating' do
      post "/api/v1/portfolio_skills/#{owned_by_b.skill.id}/override",
           params: { override: { override_level: 2, assessor_notes: 'seen live' } },
           headers: assessor_headers(org_b)

      expect(response).to have_http_status(:created)
    end
  end

  describe 'another organisation' do
    it 'cannot export a portfolio it does not own' do
      get "/api/v1/portfolios/#{owned_by_b.portfolio.id}/export",
          params: { format: 'json' }, headers: assessor_headers(org_a)

      expect(response).to have_http_status(:not_found)
    end

    it 'cannot override a rating it does not own, and nothing is stored' do
      post "/api/v1/portfolio_skills/#{owned_by_b.skill.id}/override",
           params: { override: { override_level: 1, assessor_notes: 'not mine' } },
           headers: assessor_headers(org_a)

      expect(response).to have_http_status(:not_found)
      expect(AssessorOverride.count).to eq(0)
    end

    it 'cannot read a fit/gap report of a portfolio it does not own' do
      vacancy = Vacancy.create!(tenant_id: org_b.id, created_by: 1, role_title: 'Backend')
      FitGapReport.create!(portfolio: owned_by_b.portfolio, vacancy: vacancy, skill_comparisons: [{ skill_label: 'Ruby' }])

      get "/api/v1/portfolios/#{owned_by_b.portfolio.id}/fitgap/#{vacancy.id}", headers: assessor_headers(org_a)

      expect(response).to have_http_status(:not_found)
    end
  end
end
