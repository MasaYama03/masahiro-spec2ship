# frozen_string_literal: true

# Builds the smallest realistic data set for a spec: organisations, an assessor
# token, and a finished interview with its portfolio. Records are created with
# an explicit tenant_id so a spec never depends on request-scoped globals.
module World
  Dataset = Struct.new(:organization, :assessment, :session, :portfolio, :skill, keyword_init: true)

  def create_org(slug)
    Organization.create!(name: "Org #{slug}", scheme: slug, identifier: slug, host: "#{slug}.test")
  end

  def assessor_headers(org, user_id: 1)
    token = JsonWebToken.encode({ user_id: user_id, role: 'admin', scheme: org.scheme })
    { 'Authorization' => "Bearer #{token}" }
  end

  def create_dataset(org, level: 3, confidence: 'high')
    assessment = Assessment.create!(tenant_id: org.id, created_by: 1, name: 'Backend role', time_limit_min: 30)
    session = Session.create!(tenant_id: org.id, assessment: assessment, status: 'ended', end_reason: 'manual_assessor')
    portfolio = Portfolio.create!(session: session, generation_status: 'complete', generated_at: Time.current)
    skill = portfolio.portfolio_skills.create!(
      skill_label: 'Ruby', ai_level: level, ai_confidence: confidence, competency_summary: 'Works independently.'
    )
    Dataset.new(organization: org, assessment: assessment, session: session, portfolio: portfolio, skill: skill)
  end
end
