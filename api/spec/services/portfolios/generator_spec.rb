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

  it 'stores medium confidence for a skill that was promoted without judgement' do
    CoverageMap.create!(session: session, skill_label: 'Ruby', is_discovered: true, state: 'covered', probe_count: 4, auto_advanced: true)

    portfolio = generate_with(model_answer('Ruby', 'high'))

    expect(portfolio.portfolio_skills.find_by!(skill_label: 'Ruby').ai_confidence).to eq('medium')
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

  describe 'saving' do
    let(:data) { create_dataset(org) }

    def regenerate(answer)
      client = instance_double(Gemini::HttpClient, generate_content: answer)
      described_class.new(session: data.session, gemini_client: client).call
    end

    def answer_with(*skills)
      { 'configured_skills' => [], 'discovered_skills' => skills.map { |label, level| skill_entry(label, level) } }
    end

    def skill_entry(label, level)
      { 'skill_label' => label, 'level' => level, 'confidence' => 'high', 'evidence' => [], 'competency_summary' => 'x' }
    end

    it 'keeps an assessor override when the same skill is generated again' do
      override = AssessorOverride.create!(portfolio_skill: data.skill, ai_level: 3, override_level: 2, overridden_by: 1)

      regenerate(answer_with(['Ruby', 3]))

      expect(AssessorOverride.exists?(override.id)).to be(true)
    end

    it 'refuses a level it cannot read instead of storing level 1' do
      expect { regenerate(answer_with(['Go', 'unknown'])) }.to raise_error(ArgumentError, /Go/)

      expect(data.portfolio.reload.generation_status).to eq('failed')
      expect(data.portfolio.portfolio_skills.where(skill_label: 'Go')).to be_empty
    end

    it 'keeps the earlier skills when saving fails halfway' do
      expect { regenerate(answer_with(['Ruby', 4], ['Go', 'unknown'])) }.to raise_error(ArgumentError)

      expect(data.portfolio.portfolio_skills.find_by(skill_label: 'Ruby').ai_level).to eq(3)
    end

    it 'reads a level written as text like L4' do
      regenerate(answer_with(['Ruby', 'L4']))

      expect(data.portfolio.portfolio_skills.find_by!(skill_label: 'Ruby').ai_level).to eq(4)
    end
  end
end
