# 03. Release decision

## Decision for v1.0.2

**Releasable, with the risks below accepted by the repository owner.**

`v1.0.1` is superseded. It was released while two findings were still rated P2, AUD-19 (a second connection could drop turns) and AUD-22 (a half-spoken sentence could be lost). On re-reading the brief's rule that any data-integrity issue is at least P1, both are P1, the same rule that made AUD-18 a P1. They are fixed in `v1.0.2`, each with a failing check first. Use `v1.0.2`, not `v1.0.1`.

At the first tag, `v1.0.0`, two P1 findings were open (AUD-06 and AUD-18) and the honest call was **blocked**. Both are now fixed and locked by checks that failed first. While reviewing the rest of the audio path before this call, I found and fixed a third P1 (AUD-21). No P0 or P1 finding is open, and all automated checks pass.

The brief says to block on a real data or logic risk, or to ship with the risk disclosed, a named owner and an explicit acceptance. Every P0 and P1 I identified is fixed. What remains is accepted and documented: the open P2 and P3 findings, which are known defects (for example AUD-23), and the things the checks cannot see, such as the audio path running with real audio. I am shipping with them disclosed.

## What the gate checks

The release gate (`.github/workflows/release.yml`) runs on a version tag and reports one status for it:

| Check | How |
|---|---|
| Automated checks | The same CI as every change: API specs on PostgreSQL and Redis, web tests, type check and build. The release is blocked if any fails |
| Open findings | `scripts/release-status.mjs` reads the table in `assessment/01-audit.md`. The release is blocked while any P0 or P1 finding is not marked fixed. It also blocks if the table cannot be read |
| The gate itself | Its own tests run first |

If the status is releasable the workflow publishes a release with `RELEASE_NOTES.md`. If it is blocked the run is red and nothing is published.

## What it found

All P0 and P1 findings are fixed: the production boot, tenant isolation for web requests, login organisation, the fit/gap contract, portfolio confidence and saving, a transcript turn lost on a failed save (AUD-18), a skill promoted without judgement (AUD-06), and an interview ended early by a closing phrase (AUD-21). The red-to-green record is in `02-quality-system.md`.

Open and not blocking: AUD-08 to AUD-13, AUD-20, AUD-23 and AUD-24 (P2 and P3).

## Risks accepted with this release

| Risk | Why it is accepted |
|---|---|
| The audio path was read, not run. I read the socket middleware, the coverage socket and the Gemini client in full, but nothing ran with real audio or a real model, so echo handling, timing and reconnection are not proven | The full static read found AUD-21 and AUD-22 (both P1, fixed) and AUD-23 (P2, open). AUD-19 (P1, fixed) came from the earlier partial read. Running it needs a real model and audio, which this exercise does not have |
| Background jobs and the audio sockets run without a tenant scope | By design. Each works from a session id it already holds. Changing it touches the audio path, which has few tests |
| AUD-23 is open | It needs a rare condition (a corrupt message reaching a callback) and is not seen in a normal interview |
| The registry that lets a new connection replace the old one lives in one server process | Several processes would need a shared registry. The deployment is not described in this exercise |
| The web does not yet show `transcript_save_failed` or the `auto_advanced` flag | The server sends and stores them. The screens ignore them until the web is updated |
| The API dependencies have known advisories (AUD-24), among them a critical one in `websocket-driver`, which the audio socket uses, and Rails 7.0 is no longer maintained | Rated P2: a weakness in a library, not wrong behaviour of this code, so it does not meet the brief's P1. Not fixed here: the safe update and a Rails upgrade need their own testing, and the web scan is clean. If the owner rates it P1, the release must be re-decided |
| Skills that were already stored before the AUD-06 migration are not flagged | The data does not record which were promoted |

## Who owns the risk

| Item | Owner |
|---|---|
| The decision to ship, and the acceptance of the risks above | The repository owner, MasaYama03 |
| Updating the API gems and planning the Rails upgrade (AUD-24) | The platform engineering team, as the next step |
| Running the audio path with a real model, and AUD-23 | The platform engineering team, as the next step |
| Showing the new messages in the web | The web team, as the next step |

The team roles are placeholders because the case study has no organisation chart.

## Recommendation

Ship `v1.0.2`. Next, run an interview with a real model and audio before relying on the audio path in production, fix AUD-23, and show the two new messages in the web.

## History: the decision for v1.0.0

The first tag was blocked. This is what the gate checked and found then.

A summary of that call: two P1 findings were open, AUD-06 (a skill promoted to covered without judging evidence) and AUD-18 (a failed transcript save only logged, so a turn could be lost), plus an audio path that was only partly reviewed. The gate reported blocked and the run was red. Both findings were fixed afterwards, see above.
