# Release notes

## v1.0.2: status RELEASABLE, risks accepted

`v1.0.1` is superseded: it shipped with two data-integrity findings that I had rated P2 and that are P1 under the brief's rule. Use `v1.0.2`. The decision and the risks accepted are in [`assessment/03-release-decision.md`](assessment/03-release-decision.md).

### What this version claims to deliver

Everything in v1.0.1, plus:

- A half-spoken sentence is no longer lost when the model connection closes or the client is replaced during a reconnect (AUD-22). Buffered text is handed over as a turn first.
- A second connection on the same interview now replaces the first instead of colliding on the turn number (AUD-19). The older socket is told with the code `replaced`. A session is no longer ended by a grace timer when its candidate has come back.

### Known issues, open at this tag

| ID | Severity | Summary |
|---|---|---|
| AUD-23 | P2 | No global event-loop error handler for socket callbacks |
| AUD-24 | P2 | A dependency scan of the API reports known advisories (2 critical, 26 high), and Rails 7.0 is no longer maintained. The web scan is clean |
| AUD-12 | P2 | The tenant is taken from an unverified claim on routes without a token |
| AUD-08 to AUD-11, AUD-13, AUD-20 | P2 / P3 | See the assessment |

The audio path was read in full but not run with real audio or a real model. The registry that replaces a connection lives in one server process. The web does not yet show `transcript_save_failed`, `replaced` or the `auto_advanced` flag.

### Changes to know before upgrading

None: no migration.

## v1.0.1: status RELEASABLE, risks accepted

The release gate for this tag should report **releasable**: all automated checks pass and no P0 or P1 finding is open. The decision, the risks accepted and their owner are in [`assessment/03-release-decision.md`](assessment/03-release-decision.md).

### What this version claims to deliver

Everything in v1.0.0, plus three fixes found by the audit and locked by checks that failed first:

- A transcript turn that cannot be saved is no longer lost silently (AUD-18). The save is retried three times. If it still fails, the failure is logged, no coverage analysis is queued for that turn, and the browser receives a `transcript_save_failed` message.
- A skill the worker promotes to covered without anyone judging the evidence is flagged `auto_advanced`, and the portfolio reports at most medium confidence for it (AUD-06). The way an interview ends is unchanged.
- A closing phrase in the model's text no longer ends the interview by itself (AUD-21). It is trusted only after all skills are covered, a wrap-up was injected, or a time warning of one minute or less was sent.

### Known issues, open at this tag

| ID | Severity | Summary |
|---|---|---|
| AUD-22 | P2 | A half-spoken sentence can be lost when the model connection closes mid-turn |
| AUD-23 | P2 | No global event-loop error handler for socket callbacks |
| AUD-24 | P2 | A dependency scan of the API reports known advisories (2 critical, 26 high), and Rails 7.0 is no longer maintained. The web scan is clean. Found after this tag |
| AUD-12 | P2 | The tenant is taken from an unverified claim on routes without a token |
| AUD-08 to AUD-11, AUD-13, AUD-19, AUD-20 | P2 / P3 | See the assessment |

The audio path was read in full but not run with real audio or a real model. Background jobs and the audio sockets run without a tenant scope by design. The web does not yet show `transcript_save_failed` or the `auto_advanced` flag.

### Changes to know before upgrading

- A migration adds `coverage_maps.auto_advanced` (default false). Rows from before the migration are not flagged.

## v1.0.0: status BLOCKED

The release gate for this tag reports **blocked**. The reasons are in [`assessment/03-release-decision.md`](assessment/03-release-decision.md). The notes below say what this version claims to deliver, so the claim can be checked against that decision.

### What this version claims to deliver

The platform with the defects found in the assessment ([`assessment/01-audit.md`](assessment/01-audit.md)) fixed where they could be fixed without a product decision, and with a quality net around it.

**Fixed**
- The production environment now loads, and the application loads with eager loading on.
- Login takes the organisation from the user's own record. The header sent by the client no longer chooses it, and a user without an organisation cannot log in.
- Portfolio, rating, export and fit/gap lookups are limited to the caller's organisation. A web request with no organisation sees no rows.
- The fit/gap table shows the required level and marks human overrides.
- Portfolio confidence is computed from the interview coverage instead of being taken from the model.
- A level the model returns that cannot be read fails the generation instead of being stored as level 1. Saving is one transaction, and an assessor's override survives a repeated run.
- The discovered skills card shows L1 to L5 and calls only high confidence confirmed.

**Added**
- A workflow gate: pull request template, linked spec with acceptance criteria and design plan, and a required test, checked on every pull request.
- CI on every push and pull request: API specs on PostgreSQL and Redis, web tests, type check and build.
- A release gate on version tags that reports releasable or blocked.

### Known issues, open at this tag

| ID | Severity | Summary |
|---|---|---|
| AUD-06 | P1 | A skill can be marked covered after four probes without evidence being judged |
| AUD-18 | P1 | A failed transcript save is only logged and the turn is lost |
| AUD-12 | P2 | The tenant is taken from an unverified claim on routes without a token |
| AUD-08 to AUD-11, AUD-13, AUD-19, AUD-20 | P2 / P3 | See the assessment |

Background jobs and the audio sockets run without a tenant scope by design. The Gemini live client, reconnection and coverage injection were not reviewed.

### Changes to know before upgrading

- A migration adds `users.tenant_id`. Existing users are assigned the first organisation, the one the old login fell back to. Check each user's organisation after migrating.
- Login ignores `X-Tenant-Scheme`.
- Production refuses to start without `GEMINI_API_KEY`, `GEMINI_LIVE_MODEL`, `GEMINI_FLASH_MODEL` and `GEMINI_PRO_MODEL`.
- Portfolio generation can now fail with a message naming the skill when the model returns a level that cannot be read. It can be regenerated.
