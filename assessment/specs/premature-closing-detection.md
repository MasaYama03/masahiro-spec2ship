# The interview is not ended early because the model said a closing phrase

## Spec

When the model's spoken text contains a closing phrase such as "good luck", "thank you for your time" or "sampai jumpa", the audio socket treats it as the end of the interview. It marks coverage as pending and, 15 seconds later, ends the session with the reason `all_covered`, even if the system never told the model to wrap up and skills are still uncovered (AUD-21). The interview is cut short, the session is labelled as fully covered, and the portfolio is built from an incomplete interview.

A closing phrase is now trusted only when the system has already asked the model to close: all skills are covered, a wrap-up signal was injected, or a time warning of one minute or less (or the ceiling) was sent. Otherwise the phrase is logged and ignored.

## Acceptance criteria

- Given an interview where skills are still uncovered and no wrap-up or time signal was sent
- When the model says a closing phrase
- Then the interview is not marked as closing and no end is scheduled
- Given an interview where all skills are covered
- When the model says a closing phrase
- Then the end is scheduled as before
- Given an interview where a wrap-up signal was injected
- When the model says a closing phrase
- Then the end is scheduled as before
- Given an interview where the one-minute time warning was sent
- When the model says a closing phrase
- Then the end is scheduled as before

## Design plan

`build_on_output_transcription` in `api/app/channels/audio_websocket_middleware.rb` checks a new `closing_expected?(state)` before honouring `ai_closing_detected?`. The phrase list and the way an interview ends in the expected cases do not change. Specs call the callback directly with a fake browser socket and a captured timer, with no real model and no audio.
