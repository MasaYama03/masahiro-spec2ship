# A transcript turn that cannot be saved is not lost silently

## Spec

During an audio interview each candidate and model turn is saved as a transcript turn. The portfolio and the coverage are built from those turns. Today a failed save is only written to the log: the turn is gone, the browser is still told it was transcribed, and the coverage analysis is still queued for a turn that does not exist (AUD-18).

A save is retried a few times, because database failures are often brief. If it still fails, the failure is logged with the session and turn number, the coverage analysis is not queued for that turn, and the browser receives a `transcript_save_failed` message so the gap is visible. A duplicate turn is still skipped quietly.

## Acceptance criteria

- Given a save that fails once and then works
- When the turn is saved
- Then the turn is stored and the save reports success
- Given a save that keeps failing
- When the turn is saved
- Then the save reports failure and no turn is stored
- Given a turn that already exists
- When it is saved again
- Then it is skipped and reported as saved, with no second row
- Given a candidate turn whose save keeps failing
- When the transcription arrives
- Then the browser receives `transcript_save_failed` for that turn and the coverage analysis is not queued
- Given a candidate turn that saves normally
- When the transcription arrives
- Then the coverage analysis is queued and no failure message is sent

## Design plan

Only `save_transcript_turn` and its two callers in `api/app/channels/audio_websocket_middleware.rb` change. The save returns true or false. The callers queue the coverage analysis only on success and send the failure message through the event loop. No migration and no change to the stored data. How the web screen shows `transcript_save_failed` is not part of this change. Specs call the middleware methods directly, with no real model and no audio.
