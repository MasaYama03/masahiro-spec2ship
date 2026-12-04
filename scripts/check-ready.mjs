// Definition-of-Ready / Definition-of-Done gate for pull requests.
//
// A change that touches application code may not proceed unless it carries
// its inputs (a linked spec with acceptance criteria and a design plan) and
// its proof (a test change). Green is earned: removing or skipping a test is
// itself a blocking finding.
import { execFileSync } from 'node:child_process'
import { appendFileSync, existsSync, readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

export const SPEC_DIR = 'assessment/specs'

const CODE_PATH = [/^api\/(app|config|db|lib)\//, /^web\/src\//]
const TEST_PATH = [/^api\/spec\//, /^web\/.*\.(test|spec)\.[jt]sx?$/, /^web\/tests?\//]
const SKIP_MARKER =
  /\b(xit|xdescribe|xcontext|pending|skip)\b|\b(it|test|describe|context)\.(skip|only)\b|\b(fit|fdescribe)\b/
const NON_SPEC_FILES = new Set(['README.md', 'TEMPLATE.md'])
const MIN_SECTION_CHARS = 20

export const isCodeFile = file => CODE_PATH.some(rx => rx.test(file))
export const isTestFile = file => TEST_PATH.some(rx => rx.test(file))

export function extractSpecPaths(body) {
  const rx = new RegExp(`${SPEC_DIR}/[\\w.-]+\\.md`, 'g')
  const found = new Set(body.match(rx) ?? [])
  return [...found].filter(p => !NON_SPEC_FILES.has(p.split('/').pop()))
}

export function sectionBody(markdown, heading) {
  const lines = markdown.split(/\r?\n/)
  const start = lines.findIndex(l => l.trim().toLowerCase() === `## ${heading}`.toLowerCase())
  if (start === -1) return ''
  const rest = lines.slice(start + 1)
  const end = rest.findIndex(l => /^##\s/.test(l))
  return (end === -1 ? rest : rest.slice(0, end)).join('\n').trim()
}

function hasGivenWhenThen(text) {
  return ['given', 'when', 'then'].every(word => new RegExp(`\\b${word}\\b`, 'i').test(text))
}

export function checkSpec(markdown) {
  const problems = []
  if (sectionBody(markdown, 'Spec').length < MIN_SECTION_CHARS) {
    problems.push('the "## Spec" section is missing or empty')
  }
  if (!hasGivenWhenThen(sectionBody(markdown, 'Acceptance criteria'))) {
    problems.push('"## Acceptance criteria" must contain Given / When / Then')
  }
  if (sectionBody(markdown, 'Design plan').length < MIN_SECTION_CHARS) {
    problems.push('the "## Design plan" section is missing or empty')
  }
  return problems
}

export function evaluate({ body, changedFiles, removedFiles, addedTestLines, readFile, exists }) {
  const findings = []
  const touchesCode = changedFiles.some(isCodeFile)

  if (touchesCode) {
    const specs = extractSpecPaths(body ?? '')
    const missing = specs.filter(p => !exists(p))
    const linked = specs.filter(p => exists(p))
    findings.push({
      rule: 'spec-linked',
      ok: linked.length > 0 && missing.length === 0,
      message:
        linked.length > 0 && missing.length === 0
          ? `linked: ${linked.join(', ')}`
          : `no existing spec under ${SPEC_DIR}/ is linked in the PR description`,
    })

    const incomplete = linked.flatMap(p => checkSpec(readFile(p)).map(m => `${p}: ${m}`))
    findings.push({
      rule: 'spec-complete',
      ok: linked.length > 0 && incomplete.length === 0,
      message: linked.length > 0 && incomplete.length === 0 ? 'spec, acceptance criteria and design plan present' : incomplete.join('; ') || 'nothing to check',
    })

    const hasTest = changedFiles.some(isTestFile)
    findings.push({
      rule: 'tests-with-code',
      ok: hasTest,
      message: hasTest ? 'a test changed with the code' : 'application code changed without any test change',
    })
  }

  const removedTests = removedFiles.filter(isTestFile)
  const skipped = addedTestLines.filter(l => SKIP_MARKER.test(l))
  findings.push({
    rule: 'no-test-weakened',
    ok: removedTests.length === 0 && skipped.length === 0,
    message:
      removedTests.length === 0 && skipped.length === 0
        ? 'no test removed or skipped'
        : [...removedTests.map(f => `test removed: ${f}`), ...skipped.map(l => `skip marker added: ${l.trim()}`)].join('; '),
  })

  return { ok: findings.every(f => f.ok), touchesCode, findings }
}

export function renderSummary(result) {
  const status = result.ok ? 'READY' : 'BLOCKED'
  const rows = result.findings.map(f => `| ${f.ok ? 'pass' : 'FAIL'} | ${f.rule} | ${f.message} |`)
  const scope = result.touchesCode ? '' : '\n_No application code changed, so spec and test inputs are not required._\n'
  return `## Definition of Ready: ${status}\n${scope}\n| Result | Check | Detail |\n|---|---|---|\n${rows.join('\n')}\n`
}

function git(...args) {
  return execFileSync('git', args, { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 })
}

function readDiff(base, head) {
  const names = git('diff', '--name-status', `${base}...${head}`)
    .split('\n')
    .filter(Boolean)
    .map(line => line.split('\t'))
  const changedFiles = names.map(cols => cols[cols.length - 1])
  const removedFiles = names.filter(cols => cols[0] === 'D').map(cols => cols[1])
  const testFiles = changedFiles.filter(isTestFile)
  const addedTestLines = testFiles.length
    ? git('diff', '-U0', `${base}...${head}`, '--', ...testFiles)
        .split('\n')
        .filter(l => l.startsWith('+') && !l.startsWith('+++'))
        .map(l => l.slice(1))
    : []
  return { changedFiles, removedFiles, addedTestLines }
}

function main() {
  const { PR_BODY = '', BASE_SHA, HEAD_SHA, GITHUB_STEP_SUMMARY } = process.env
  if (!BASE_SHA || !HEAD_SHA) {
    console.error('BASE_SHA and HEAD_SHA are required')
    process.exit(2)
  }
  const result = evaluate({
    body: PR_BODY,
    ...readDiff(BASE_SHA, HEAD_SHA),
    readFile: p => readFileSync(p, 'utf8'),
    exists: p => existsSync(p),
  })
  const summary = renderSummary(result)
  console.log(summary)
  if (GITHUB_STEP_SUMMARY) appendFileSync(GITHUB_STEP_SUMMARY, summary)
  process.exit(result.ok ? 0 : 1)
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) main()
