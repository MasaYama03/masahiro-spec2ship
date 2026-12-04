import assert from 'node:assert/strict'
import { test } from 'node:test'
import { checkSpec, evaluate, extractSpecPaths, sectionBody } from './check-ready.mjs'

const GOOD_SPEC = `# Example

## Spec
Portfolio lookups must be limited to the caller's organisation.

## Acceptance criteria
- Given an assessor of organisation A
- When they request a portfolio of organisation B
- Then the API answers 404

## Design plan
Scope every portfolio query through its session, which is tenant scoped.
`

const base = {
  body: 'Spec: assessment/specs/tenant-isolation.md',
  changedFiles: ['api/app/models/portfolio.rb', 'api/spec/models/portfolio_spec.rb'],
  removedFiles: [],
  addedTestLines: [],
  readFile: () => GOOD_SPEC,
  exists: () => true,
}

const failed = result => result.findings.filter(f => !f.ok).map(f => f.rule)

test('a change with spec, criteria, plan and a test is ready', () => {
  assert.equal(evaluate(base).ok, true)
})

test('code without a linked spec is blocked', () => {
  const result = evaluate({ ...base, body: 'Fixes a thing' })
  assert.deepEqual(failed(result), ['spec-linked', 'spec-complete'])
})

test('a link to a spec file that does not exist is blocked', () => {
  const result = evaluate({ ...base, exists: () => false })
  assert.ok(failed(result).includes('spec-linked'))
})

test('a spec without Given/When/Then or a design plan is blocked', () => {
  const thin = '## Spec\nSomething that is long enough to count.\n\n## Acceptance criteria\nIt works.\n'
  const result = evaluate({ ...base, readFile: () => thin })
  assert.deepEqual(failed(result), ['spec-complete'])
  assert.equal(checkSpec(thin).length, 2)
})

test('code without a test change is blocked', () => {
  const result = evaluate({ ...base, changedFiles: ['api/app/models/portfolio.rb'] })
  assert.deepEqual(failed(result), ['tests-with-code'])
})

test('removing a test file is blocked even when everything else is present', () => {
  const result = evaluate({ ...base, removedFiles: ['api/spec/models/old_spec.rb'] })
  assert.deepEqual(failed(result), ['no-test-weakened'])
})

test('skipping or focusing a test is blocked', () => {
  for (const line of ["  xit 'works' do", "  it.skip('works', () => {})", "  skip 'later'", "  test.only('x', () => {})"]) {
    const result = evaluate({ ...base, addedTestLines: [line] })
    assert.deepEqual(failed(result), ['no-test-weakened'], line)
  }
})

test('a docs-only change needs no spec or test, but still may not weaken tests', () => {
  const docs = { ...base, body: '', changedFiles: ['README.md'] }
  assert.equal(evaluate(docs).ok, true)
  assert.equal(evaluate({ ...docs, removedFiles: ['web/src/a.test.ts'] }).ok, false)
})

test('template and readme files do not count as a linked spec', () => {
  assert.deepEqual(extractSpecPaths('assessment/specs/TEMPLATE.md assessment/specs/README.md'), [])
  assert.deepEqual(extractSpecPaths('see assessment/specs/a-b.md.'), ['assessment/specs/a-b.md'])
})

test('sectionBody stops at the next heading', () => {
  assert.equal(sectionBody('## A\none\n## B\ntwo', 'A'), 'one')
})
