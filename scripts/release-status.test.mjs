import { test } from 'node:test'
import assert from 'node:assert/strict'
import { parseFindings, evaluateRelease, renderSummary } from './release-status.mjs'

const table = [
  '| ID | Sev | Type | Layer | Finding | Impact | Evidence | Status |',
  '|---|---|---|---|---|---|---|---|',
  '| AUD-01 | P1 | BUILD | api | a | b | c | Fixed (abc1234) |',
  '| AUD-02 | P1 | BUILD | api | a | b | c | Fixed for web requests (abc). **Stated limit:** x |',
  '| AUD-06 | P1 | BUILD | api | a | b | c | **Open: blocks the release.** y |',
  '| AUD-09 | P2 | SPEC | spec | a | b | c | Open |',
].join('\n')

test('reads one finding per audit row, with severity and status', () => {
  const findings = parseFindings(table)
  assert.equal(findings.length, 4)
  assert.deepEqual(findings[0], { id: 'AUD-01', severity: 'P1', status: 'Fixed (abc1234)' })
})

test('a fixed P1 does not block, an open P2 does not block', () => {
  const findings = parseFindings(table).filter(f => f.id !== 'AUD-06')
  const result = evaluateRelease({ findings, ciResult: 'success' })
  assert.equal(result.releasable, true)
})

test('an open P1 blocks even when every automated check passed', () => {
  const result = evaluateRelease({ findings: parseFindings(table), ciResult: 'success' })
  assert.equal(result.releasable, false)
  assert.match(result.reasons.join(' '), /AUD-06/)
})

test('failed automated checks block even with no open finding', () => {
  const findings = parseFindings(table).filter(f => f.id !== 'AUD-06')
  const result = evaluateRelease({ findings, ciResult: 'failure' })
  assert.equal(result.releasable, false)
})

test('an unreadable audit blocks instead of passing by default', () => {
  const result = evaluateRelease({ findings: [], ciResult: 'success' })
  assert.equal(result.releasable, false)
})

test('the summary names the version and the verdict in plain words', () => {
  const result = evaluateRelease({ findings: parseFindings(table), ciResult: 'success' })
  const text = renderSummary({ tag: 'v1.0.0', result, openCount: { total: 4, blocking: 1 } })
  assert.match(text, /## v1\.0\.0: BLOCKED/)
})
