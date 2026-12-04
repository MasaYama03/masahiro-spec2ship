# Portfolio confidence must follow interview coverage

## Spec

The generator stores the confidence value returned by the language model as is. The documented rule is deterministic: high needs at least three probes and a covered state, medium needs two probes or a partial state, low is anything less. A model that over-claims therefore produces a "high" rating on a skill that was barely discussed. Confidence must be computed from the coverage data, not trusted from the model.

## Acceptance criteria

- Given a skill probed once and still initiated, and a model answer claiming high confidence
- When the portfolio is generated
- Then the stored confidence is low
- Given a skill probed three times and covered
- When the portfolio is generated
- Then the stored confidence is high
- Given a partially covered skill, or a skill with no coverage record
- When the portfolio is generated
- Then the stored confidence is medium, or low when there is no record (the safe side)

## Design plan

Derive confidence in the generator from the matching coverage map row (by skill id, or by label for discovered skills) and ignore the model's value. Unit spec in `api/spec/services/portfolios/generator_spec.rb` with a stubbed model client. The level clamp (an unreadable level becoming L1) is a known risk left out of this change and recorded in the audit. No schema change.
