# Discovered skills card must show a level label and honest confidence

## Spec

The "Discovered Skills" card prints the raw level number (`2`) instead of the level label used everywhere else (`L2`), and calls every confidence except "low" confirmed, so a medium confidence rating reads as settled. The portfolio type also declares the level as a string while the API sends an integer.

## Acceptance criteria

- Given a discovered skill with level 2
- When the card is shown
- Then the level reads L2
- Given a discovered skill with high confidence
- Then it is labelled confirmed
- Given a discovered skill with medium or low confidence
- Then it is labelled with that confidence and not confirmed

## Design plan

Move the one-line description into a small component with its own test, show the level through the shared level labels, and confirm only high confidence. The type of the level becomes a number, as the API sends it. The override display on this card is a separate known gap and stays out of this change.
