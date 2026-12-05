// Decides whether a tagged version is releasable.
// Blocked when any P0 or P1 finding in the audit is still open, or when the
// test jobs did not all succeed. Used by .github/workflows/release.yml and
// reusable for the next release: it reads only the audit table.
import { readFileSync, appendFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

export const AUDIT_PATH = 'assessment/01-audit.md'
const BLOCKING = new Set(['P0', 'P1'])

// Rows look like: | AUD-01 | P1 | BUILD | api | finding | impact | evidence | status |
export function parseFindings(markdown) {
  return markdown
    .split('\n')
    .filter(line => /^\|\s*AUD-[\w-]+\s*\|/.test(line))
    .map(line => {
      const cells = line.split('|').slice(1, -1).map(c => c.trim())
      return { id: cells[0], severity: cells[1], status: cells[cells.length - 1] }
    })
}

export function isOpen(finding) {
  return !/^(\*\*)?fixed/i.test(finding.status)
}

export function evaluateRelease({ findings, ciResult }) {
  const reasons = []
  const openBlocking = findings.filter(f => BLOCKING.has(f.severity) && isOpen(f))

  if (ciResult !== 'success') reasons.push(`Automated checks did not all pass (result: ${ciResult}).`)
  for (const f of openBlocking) reasons.push(`${f.id} (${f.severity}) is still open.`)
  if (findings.length === 0) reasons.push('No findings could be read from the audit, so nothing can be judged.')

  return { releasable: reasons.length === 0, reasons, openBlocking }
}

export function renderSummary({ tag, result, openCount }) {
  const verdict = result.releasable ? 'RELEASABLE' : 'BLOCKED'
  const lines = [`## ${tag}: ${verdict}`, '']
  if (result.releasable) {
    lines.push('All automated checks passed and no P0 or P1 finding is open.')
  } else {
    lines.push('This version must not be shipped to a client yet. Reasons:', '')
    for (const r of result.reasons) lines.push(`- ${r}`)
  }
  lines.push('', `Findings read from the audit: ${openCount.total}, open P0/P1: ${openCount.blocking}.`)
  return lines.join('\n') + '\n'
}

function main() {
  const tag = process.env.RELEASE_TAG || 'untagged'
  const ciResult = process.env.CI_RESULT || 'unknown'
  const findings = parseFindings(readFileSync(AUDIT_PATH, 'utf8'))
  const result = evaluateRelease({ findings, ciResult })
  const summary = renderSummary({ tag, result, openCount: { total: findings.length, blocking: result.openBlocking.length } })

  process.stdout.write(summary)
  if (process.env.GITHUB_STEP_SUMMARY) appendFileSync(process.env.GITHUB_STEP_SUMMARY, summary)
  process.exit(result.releasable ? 0 : 1)
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) main()
