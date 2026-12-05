# A skill promoted without judgement is not reported as high confidence

## Spec

When the interview analyzer only sees the last few turns, a skill that fell out of that window stays `partial` forever. The coverage worker therefore promotes any `partial` skill with four or more probes to `covered` on its own, with no one judging the evidence (AUD-06). The product document for the interview says a skill is covered only when there is enough behavioural evidence to defend a level. Because the portfolio sets confidence from the coverage row (high needs `covered` and three probes), a skill that was never judged can be reported as high confidence.

This change keeps the promotion, so the way an interview ends does not change, and records that it happened without judgement. A promoted skill is flagged `auto_advanced`. The flag is cleared when the analyzer later judges the skill. The portfolio reports at most medium confidence for a flagged skill.

## Acceptance criteria

- Given a skill that is `partial` with four probes and was not discussed in this analysis run
- When the coverage worker runs
- Then the skill becomes `covered` and is flagged `auto_advanced`
- Given a skill that is `partial` with three probes
- When the coverage worker runs
- Then it stays `partial` and is not flagged
- Given a skill the analyzer judges as covered
- When the coverage worker runs
- Then the skill is `covered` and is not flagged
- Given a flagged skill that the analyzer later judges
- When the coverage worker runs
- Then the flag is cleared
- Given a `covered` skill with four probes that is flagged `auto_advanced`
- When the portfolio is generated
- Then its stored confidence is medium
- Given a `covered` skill with three probes that is not flagged
- When the portfolio is generated
- Then its stored confidence is high

## Design plan

A migration adds `coverage_maps.auto_advanced`, boolean, default false, not null. Existing rows are unflagged, because the data does not record which of them were promoted; this is a stated limit. `CoverageAnalyzerWorker` sets the flag when it promotes and clears it when it applies an analyzer update. `Portfolios::Generator#confidence_for` returns medium for a flagged skill. Nothing else changes: the interview still ends the same way, and how the web screen shows the flag is not part of this change.
