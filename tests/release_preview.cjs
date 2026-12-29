// Exercise the pinned release strategy with no GitHub client or publication token.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const { execFileSync } = require('node:child_process')
require('release-please')
const { Simple } = require('release-please/build/src/strategies/simple')
const { Version } = require('release-please/build/src/version')
const { TagName } = require('release-please/build/src/util/tag-name')
const { CommitExclude } = require('release-please/build/src/util/commit-exclude')
const { parseConventionalCommits } = require('release-please/build/src/commit')
const config = require('../release-please-config.json').packages['.']
const manifest = require('../.release-please-manifest.json')
const version = Version.parse(manifest['.'])
const read = file => fs.readFileSync(file, 'utf8')

async function preview() {
  assert.equal(config['release-type'], 'simple')
  const filter = new CommitExclude({ '.': { excludePaths: config['exclude-paths'] } })
  const core = { message: 'feat(core): inventory', sha: '1'.repeat(40),
    files: ['crates/diskard-core/src/lib.rs', 'apps/macos/Views.swift'] }
  const mac = { message: 'feat(mac): window', sha: '2'.repeat(40), files: ['apps/macos/Views.swift'] }
  if (version.major === 0) core.message += '\n\nRelease-As: 1.0.0'
  const commits = filter.excludeCommits({ '.': [mac, core] })['.']
  assert.deepEqual(commits, [core])
  const strategy = new Simple({
    github: { repository: { owner: 'connectwithprakash', repo: 'diskard' } },
    component: config.component, targetBranch: 'main',
    includeComponentInTag: config['include-component-in-tag'],
    pullRequestHeader: config['pull-request-header'],
    versionFile: config['version-file'], extraFiles: config['extra-files'],
  })
  const pr = await strategy.buildReleasePullRequest(parseConventionalCommits(commits),
    { tag: new TagName(version), sha: '3'.repeat(40) })
  const next = pr.version.toString()
  if (version.major === 0) assert.equal(next, '1.0.0')
  assert.notEqual(next, manifest['.'])
  const release = await strategy.buildRelease({
    title: pr.title.toString(), body: pr.body.toString(), headBranchName: pr.headRefName,
    sha: '4'.repeat(40), files: ['Cargo.toml'], number: 123,
  })
  assert.equal(release.tag.toString(), 'v' + next)
  const allowed = ['CHANGELOG.md', 'cli-version.txt', 'Cargo.lock', 'Cargo.toml',
    'crates/diskard-core/Cargo.toml', 'crates/diskard-tui/Cargo.toml']
  assert.deepEqual(pr.updates.map(u => u.path).sort(), allowed.sort())
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'diskard-preview-'))
  try {
    for (const file of ['src/main.rs', 'crates/diskard-core/src/lib.rs',
      'crates/diskard-tui/src/lib.rs', 'apps/macos/bridge.rs', 'probes/macos/bridge.rs',
      'apps/macos/Info.plist', 'apps/macos/Cargo.toml', 'probes/macos/Cargo.toml']) {
      const dest = path.join(dir, file)
      fs.mkdirSync(path.dirname(dest), { recursive: true })
      fs.copyFileSync(file, dest)
    }
    for (const update of pr.updates) {
      const file = update.path
      const before = read(file)
      const after = update.updater.updateContent(before)
      assert.notEqual(before, after, file)
      fs.writeFileSync(path.join(dir, file), after)
    }
    fs.writeFileSync(path.join(dir, '.release-please-manifest.json'), JSON.stringify({ '.': next }))
    execFileSync('python3', ['tests/release_versions.py', '--root', dir, '--tag', 'v' + next],
      { stdio: 'inherit' })
  } finally {
    fs.rmSync(dir, { recursive: true, force: true })
  }
}
preview().catch(error => { console.error(error); process.exitCode = 1 })
