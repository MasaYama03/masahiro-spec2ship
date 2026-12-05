# 03. Release decision

## Decision

**Blocked.** Versions `v1.0.0` and `v1.0.1` must not be shipped to a client in their current state.

At `v1.0.0` two P1 findings were open (AUD-06 and AUD-18). AUD-18 was fixed afterwards and is part of `v1.0.1`; AUD-06 is still open, so the decision does not change. The tables below describe `v1.0.0` as tagged.

The tag, the release notes and the release gate exist. The gate reports the version as blocked, and I agree with it.

## What the gate checked

The release gate (`.github/workflows/release.yml`) runs on a version tag and reports one status for it:

| Check | How |
|---|---|
| Automated checks | The same CI as every change: API specs on PostgreSQL and Redis, web tests, type check and build. The release is blocked if any fails |
| Open findings | `scripts/release-status.mjs` reads the table in `assessment/01-audit.md`. The release is blocked while any P0 or P1 finding is not marked fixed. It also blocks if the table cannot be read, so a missing audit cannot pass |
| The gate itself | Its own tests run first |

If the status is releasable, the workflow publishes a release with `RELEASE_NOTES.md`. If it is blocked, the run is red and nothing is published. The verdict and its reasons are written at the top of the run, in plain words.

## What it found

All automated checks pass. Two P1 findings are open:

| ID | What | Why it is not fixed |
|---|---|---|
| AUD-06 | A skill that is partly covered is marked covered after four probes, without judging evidence. A session can end as all covered with a skill never really assessed | The rule for "covered" is ambiguous: the two product documents disagree on it (AUD-09). Fixing it means guessing a product rule |
| AUD-18 | A failed transcript save is only logged and the turn is lost, so a portfolio can rest on an incomplete interview while looking complete | It needs a product decision on how an incomplete transcript is shown. Rated P1 by the brief's rule that any data-integrity issue is at least P1 |

Also open and not blocking: AUD-08 to AUD-13, AUD-19 and AUD-20 (P2 and P3).

Two limits that the checks cannot see, stated here so they are not read as "all green":

- **Background jobs and the audio sockets run without a tenant scope.** This is deliberate, and changing it touches the audio interview path.
- **The audio interview path is only partly reviewed.** Who may open a socket is read and tested. The model client, reconnection and coverage injection were not read, and no real audio or model was used. Nothing in this pipeline would catch a fault there.

What was fixed and proven red to green is in `02-quality-system.md`.

## Recommendation

Do not ship. Ship a later version when:

1. The product owner decides when a skill counts as covered (resolves AUD-09), and AUD-06 is fixed to match, with a test.
2. The audio path is reviewed and covered by tests, at least for reconnection and ending a session.

Then tag the next version. The gate will turn green by itself when the table no longer shows an open P0 or P1 and the checks pass.

The fixes already made are safe to take regardless: each has a failing check that turned green and none was weakened.

## Who owns the risk

This version is not shipping, so no risk is being accepted. If someone decides to ship it anyway, they would be accepting both open P1 findings and the two limits above.

| Item | Owner |
|---|---|
| The decision to ship or not, and any risk acceptance | The repository owner, who cuts the release |
| The rule for "covered" (AUD-06, AUD-09) | The product owner of the platform |
| The audio path review and tests | The platform engineering team |

These are roles, not named people: the case study has no organisation chart. Whoever takes the role needs to confirm it.

## Assumptions made

- Existing users are assigned the first organisation when `users.tenant_id` is added, because that is what the old login did.
- A user without an organisation cannot log in.
- The tests use throwaway data and a stand-in for the model; nothing ran against a real model or database.
- I could not ask questions during the case study, so these were decided and written down rather than asked.
