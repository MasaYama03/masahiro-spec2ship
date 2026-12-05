# A half-spoken sentence is kept when the model connection closes

## Spec

The Gemini client collects the candidate's and the model's text in two buffers and hands a turn over only when the turn completes. If the connection closes first, or the client is replaced during a reconnect, the buffer is dropped and the replacement starts empty. A half-spoken sentence is then missing from the stored transcript, which the portfolio and the coverage are built from (AUD-22).

When the connection closes, or the client is replaced, any text still in the buffers is handed over as a turn first. A buffer that is already empty hands over nothing, so a completed turn is never saved twice.

## Acceptance criteria

- Given candidate text in the buffer and no turn complete
- When the connection closes
- Then the text is handed over as a candidate turn
- Given model text in the buffer and no turn complete
- When the connection closes
- Then the text is handed over as a model turn
- Given a turn that already completed
- When the connection closes
- Then nothing is handed over again
- Given text in the buffer
- When the client is replaced during a reconnect
- Then the text is handed over before the client goes quiet

## Design plan

In `api/app/clients/gemini/live_client.rb`, the close handler flushes both buffers before it reports the close, and `supersede!` flushes them before it silences the callbacks. `supersede!` takes `flush: false` for the case where a different connection takes over and the text belongs to an abandoned one (see the duplicate connection spec). Specs call the client's handlers directly, with no real model and no audio.
