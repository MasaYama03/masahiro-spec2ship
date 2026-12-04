# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/fitgap-contract.md
RSpec.describe FitGap::Engine do
  let(:org) { create_org('org-a') }
  let(:data) { create_dataset(org, level: 3) }
  let(:vacancy) do
    Vacancy.create!(tenant_id: org.id, created_by: 1, role_title: 'Backend').tap do |v|
      v.vacancy_skills.create!(skill_label: 'Ruby', expected_level: 4)
    end
  end
  let(:client) { instance_double(Gemini::HttpClient, generate_content: { 'culture_narrative' => 'a', 'overall_narrative' => 'b' }) }

  def row
    described_class.new(portfolio: data.portfolio, vacancy: vacancy, gemini_client: client).call.skill_comparisons.first
  end

  it 'sends the level the vacancy requires (control)' do
    expect(row['expected_level']).to eq(4)
  end

  it 'flags a rating that an assessor overrode' do
    AssessorOverride.create!(portfolio_skill: data.skill, ai_level: 3, override_level: 2, overridden_by: 1)

    expect(row['is_override']).to be(true)
    expect(row['candidate_level']).to eq(2)
  end

  it 'does not flag a rating nobody overrode' do
    expect(row['is_override']).to be(false)
  end
end
