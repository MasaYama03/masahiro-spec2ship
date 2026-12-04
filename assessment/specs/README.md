# Specs

One short file per change that touches application code. A pull request links its spec in the
description, and the Definition of Ready check (`scripts/check-ready.mjs`) reads the linked file.

A spec is the input that makes a change ready to build. It is not documentation written afterwards.

## Format

Copy `TEMPLATE.md`. Three sections are required and must not be empty:

- `## Spec`: the problem and the intended behaviour, in plain words.
- `## Acceptance criteria`: Given / When / Then, written so a test can assert them.
- `## Design plan`: how the change will be made, in a few sentences.

`README.md` and `TEMPLATE.md` cannot be linked as a spec.
