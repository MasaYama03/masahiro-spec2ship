# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/portfolio-confidence.md
RSpec.describe Portfolios::Generator do
  let(:org) { create_org('org-a') }
  let(:assessment) { Assessment.create!(tenant_id: org.id, created_by: 1, name: 'Backend role', time_limit_min: 30) }
  let(:session) { Session.create!(tenant_id: org.id, assessment: assessment, status: 'ended', end_reason: 'manual_assessor') }

  def model_answer(label, confidence)
    { 'configured_skills' => [], 'discovered_skills' => [
      { 'skill_label' => label, 'level' => 3, 'confidence' => confidence, 'evidence' => [], 'competency_summary' => 'x' }
    ] }
  end

  def generate_with(answer)
    client = instance_double(Gemini::HttpClient, generate_content: answer)
    described_class.new(session: session, gemini_client: client).call
  end

  it 'stores low confidence for a barely probed skill even if the model claims high' do
    CoverageMap.create!(session: session, skill_label: 'Ruby', is_discovered: true, state: 'initiated', probe_count: 1)

    portfolio = generate_with(model_answer('Ruby', 'high'))

    expect(portfolio.portfolio_skills.find_by!(skill_label: 'Ruby').ai_confidence).to eq('low')
  end

  it 'stores high confidence for a skill probed three times and covered' do
    CoverageMap.create!(session: session, skill_label: 'Ruby', is_discovered: true, state: 'covered', probe_count: 3)

    portfolio = generate_with(model_answer('Ruby', 'high'))

    expect(portfolio.portfolio_skills.find_by!(skill_label: 'Ruby').ai_confidence).to eq('high')
  end

  it 'stores medium confidence for a partially covered skill' do
    CoverageMap.create!(session: session, skill_label: 'Ruby', is_discovered: true, state: 'partial', probe_count: 1)

    portfolio = generate_with(model_answer('Ruby', 'high'))

    expect(portfolio.portfolio_skills.find_by!(skill_label: 'Ruby').ai_confidence).to eq('medium')
  end

  it 'stores low confidence when the skill has no coverage record' do
    portfolio = generate_with(model_answer('Ruby', 'high'))

    expect(portfolio.portfolio_skills.find_by!(skill_label: 'Ruby').ai_confidence).to eq('low')
  end
end
