# Only the right people may open an interview socket

## Spec

The audio interview socket accepts either a candidate's invite token or an assessor's signed token. The connection check decides who gets a session. It is the entry to the product's main function and had no test.

## Acceptance criteria

- Given an invite token for a live session and the matching session id in the address
- When the candidate connects
- Then the session is returned
- Given an assessor token for the organisation that owns the session
- When they connect
- Then the session is returned
- Given an assessor token for another organisation, an invite token with a different session id, an ended session, an unknown token, no credentials or a token signed with the wrong secret
- When they connect
- Then no session is returned and the reason is given

## Design plan

This change adds checks only; behaviour is unchanged. Specs in `api/spec/channels/audio_websocket_auth_spec.rb` call the connection check directly, with no real model and no audio. Streaming, reconnection and coverage injection stay untested.
