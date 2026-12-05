# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/auto-advanced-confidence.md
RSpec.describe CoverageAnalyzerWorker do
  let(:org) { create_org('org-cov') }
  let(:assessment) { Assessment.create!(tenant_id: org.id, created_by: 1, name: 'Backend role', time_limit_min: 30) }
  let(:session) { Session.create!(tenant_id: org.id, assessment: assessment, status: 'active', started_at: 1.minute.ago) }

  def map_for(label, state:, probes:, auto_advanced: false)
    CoverageMap.create!(session: session, skill_label: label, is_discovered: true,
                        state: state, probe_count: probes, auto_advanced: auto_advanced)
  end

  def run_with(skill_updates = [])
    analyzer = instance_double(Coverage::Analyzer, call: { skill_updates: skill_updates, discovered_skills: [] })
    allow(Coverage::Analyzer).to receive(:new).and_return(analyzer)
    described_class.new.perform(session.id, 1)
  end

  it 'promotes a stale partial skill with four probes and flags it' do
    stale = map_for('Ruby', state: 'partial', probes: 4)

    run_with

    expect(stale.reload).to have_attributes(state: 'covered', auto_advanced: true)
  end

  it 'leaves a partial skill with three probes alone (control)' do
    young = map_for('Ruby', state: 'partial', probes: 3)

    run_with

    expect(young.reload).to have_attributes(state: 'partial', auto_advanced: false)
  end

  it 'does not flag a skill the analyzer judged as covered' do
    judged = map_for('Ruby', state: 'partial', probes: 4)

    run_with([{ coverage_map_id: judged.id, new_state: 'covered', new_probe_count: 4, last_signal: 'clear examples' }])

    expect(judged.reload).to have_attributes(state: 'covered', auto_advanced: false)
  end

  it 'clears the flag when the analyzer later judges the skill' do
    promoted = map_for('Ruby', state: 'covered', probes: 4, auto_advanced: true)

    run_with([{ coverage_map_id: promoted.id, new_state: 'covered', new_probe_count: 5, last_signal: 'confirmed' }])

    expect(promoted.reload.auto_advanced).to be(false)
  end
end
