# Saving a portfolio must not store a fake level or lose human decisions

## Spec

When a portfolio is saved, a level the model returns that cannot be read (missing, text, out of range) is forced to level 1 and stored as if it were real. Saving also deletes every existing skill first and then creates the new ones outside a transaction, and an assessor's override is deleted together with its skill. A failure midway leaves the portfolio without its old skills, and a job that runs again after completion silently erases human override decisions.

## Acceptance criteria

- Given a model answer with a level that cannot be read
- When the portfolio is generated
- Then generation fails with a message naming the skill, no level 1 is stored, and the portfolio is marked failed
- Given a portfolio that already has skills
- When saving fails halfway
- Then the earlier skills are still there
- Given a skill with an assessor override
- When the portfolio is generated again with the same skill
- Then the skill and its override are kept

## Design plan

Read the level strictly (a number 1 to 5, or text like L3) and raise when it cannot be read. Save inside one transaction. Update skills that already exist (matched by skill id or label) instead of deleting them, create the new ones, and remove only those the model no longer returns. Specs in `api/spec/services/portfolios/generator_spec.rb`.
