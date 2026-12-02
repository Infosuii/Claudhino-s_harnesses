import { expect, test } from 'claude-code/testing'

import { buildSnap, nextActions, taskActions } from '../hooks/board'
import type { Action, Files } from '../hooks/board'

const txt = (a?: Action) => (a && a.kind !== 'hk' ? a.text : undefined)
type On = Parameters<Extract<Parameters<typeof test>[1], (...a: never[]) => unknown>>[1]

const ROOT = '/proj'
const NOW = new Date(2026, 10, 28, 12, 0).getTime()
const BOARD = `| id | owner | status | deps | ref |
|---|---|---|---|---|
| t0-scaffold | @om | done | - | files: (generated) |
| t2-api | @om | doing | t0-scaffold | files: api/ |
| t3-web | - | todo | t0-scaffold | files: web/ |
| t4-share | - | todo | t3-web | files: web/share |
`
const MODE = `| id | value |
|---|---|
| auto | off |
| polish_at | 240 |
| freeze_at | 60 |
`
const LOG = '11:58 @alice DONE t0-scaffold app/page.tsx:1\n11:59 @alice ASK @om: which port?\n'
const base: Files = {
  me: 'om\n', deadline: '2026-11-28T18:00', plan: '## Plan\n- One-line pitch: Split bills by photo\n', design: '',
  board: BOARD, mode: MODE, log: LOG, autoLocal: '', demoLocal: '', isPaused: false,
}
const files = (over: Partial<Files> = {}) => ({ ...base, ...over })

test('board: ready tasks, my task, the clock', () => {
  const s = buildSnap(ROOT, files(), NOW)
  expect(s.minsLeft).toBe(360)
  expect(s.phase).toBe('build')
  expect(s.tasks.filter(t => t.isReady).map(t => t.id)).toEqual(['t3-web'])
  expect(nextActions(s)[0]?.label).toBe('Build t2-api')
  expect(taskActions(s, s.tasks[2]!).map(a => a.label)).toEqual(['Claim'])
  expect(taskActions(s, s.tasks[3]!)).toEqual([])
})

test('next step follows the day', () => {
  expect(txt(nextActions(buildSnap(ROOT, files({ me: '' }), NOW))[0])).toBe('/hackathon:setup')
  expect(txt(nextActions(buildSnap(ROOT, files({ plan: '- One-line pitch:\n' }), NOW))[0])).toBe('/hackathon:kickoff')
  expect(txt(nextActions(buildSnap(ROOT, files({ deadline: '2026-11-28T12:30' }), NOW))[0])).toBe('/hackathon:ship')
  expect(txt(nextActions(buildSnap(ROOT, files({ deadline: '2026-11-28T11:00' }), NOW))[0])).toBe('/hackathon:postmortem')
  const noMine = files({ board: BOARD.replace('| t2-api | @om | doing', '| t2-api | @om | done') })
  const a = nextActions(buildSnap(ROOT, noMine, NOW))[0]
  expect(a?.kind === 'hk' ? a.args : []).toEqual(['claim', 't3-web'])
})

test('humans-only switches are copied, not run', () => {
  const s = buildSnap(ROOT, files(), NOW)
  const p = nextActions(s)
  expect(p.every(a => !(a.kind === 'hk' && a.args.join(' ').startsWith('auto on')))).toBe(true)
  const auto = buildSnap(ROOT, files({ mode: MODE.replace('| auto | off |', '| auto | on |\n| auto_until | 0 |') }), NOW)
  expect(auto.isAuto).toBe(true)
})

// The engine, as far as the panel uses it: a project at /proj with the files above.
function engine(on: On, ran: string[][], sent: string[]) {
  const disk: Record<string, string> = {
    [`${ROOT}/.hackathon/PLAN.md`]: base.plan, [`${ROOT}/.hackathon/.me`]: base.me, [`${ROOT}/.hackathon/deadline`]: '2099-01-01T00:00',
    [`${ROOT}/.hackathon/state/BOARD.md`]: BOARD, [`${ROOT}/.hackathon/state/MODE.md`]: MODE, [`${ROOT}/.hackathon/state/LOG.md`]: LOG,
  }
  on('command.register', () => ({ value: { command: 'hackathon-panel' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('clock.every', () => ({ value: undefined }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('process.run', (_, e) => {
    ran.push([...e.argv])
    if (e.argv[0] === 'git') return { value: { exitCode: 0, stdout: ROOT + '\n', stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
    return { value: { exitCode: 0, stdout: 'CLAIMED t3-web', stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('fs.exists', (_, e) => ({ value: e.path in disk }))
  on('fs.read', (_, e) => (e.path in disk ? { value: disk[e.path] ?? '' } : { deny: 'missing' }))
  on('fs.list', () => ({ value: [] }))
  on('command.run', (_, e) => { sent.push(`/${e.command}${e.args ? ' ' + e.args : ''}`); return { text: '' } })
}

const PANE = {
  plugin: 'hackathon-panel', component: 'Pane', requestId: 'hackathon-panel',
  props: { title: 'Hackathon', isFocused: false, bodyColumns: 60, placement: 'dock', scroll: { offset: 0, bodyRows: 40 }, view: {} },
} as const

test('the pane shows the board and its buttons work, on every surface', async ($, on) => {
  const ran: string[][] = [], sent: string[] = [], copied: string[] = []
  engine(on, ran, sent)
  on('ui.copy', (_, e) => { copied.push(e.text); return { value: { isCopied: true } } })
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })

  for (const surface of ['terminal', 'desktop', 'vscode', 'mobile'] as const) {
    const ui = await $.ui.mount({ ...PANE, surface })
    expect((await ui.find({ type: 'Text', text: /t3-web/ }))?.text).toContain('ready')
    expect(await ui.find({ type: 'Text', text: /ASK @om/ })).toBeDefined()
    await ui.unmount()
  }

  const ui = await $.ui.mount({ ...PANE, surface: 'desktop' })
  await ui.press({ key: 'claim:t3-web' })
  expect(ran.some(a => a[0] === 'bash' && a[1] === `${ROOT}/.hackathon/bin/hk` && a[2] === 'claim' && a[3] === 't3-web')).toBe(true)
  expect((await ui.find({ type: 'Text', text: /t2-api/ }))?.text).toContain('@om')
  await ui.press({ key: 'refresh' })
  expect(ran.some(a => a[2] === 'sync')).toBe(true)
  await ui.press({ key: 'build' })
  expect(sent).toContain('/hackathon:slice')
  await ui.press({ key: 'auto-on' })
  expect(copied).toEqual(['.hackathon/bin/hk auto on 2h'])
  expect(ran.some(a => a.includes('auto') && a.includes('on'))).toBe(false)
  await ui.unmount()
})

test('no project: the pane says so and offers setup', async ($, on) => {
  on('command.register', () => ({ value: { command: 'hackathon-panel' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('clock.every', () => ({ value: undefined }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('process.run', () => ({ value: { exitCode: 128, stdout: '', stderr: 'not a git repo', isStdoutTruncated: false, isStderrTruncated: false } }))
  on('fs.exists', () => ({ value: false }))
  on('fs.list', () => ({ value: [] }))
  await $.session.start({ cwd: '/empty', surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'desktop' })
  expect((await ui.find({ type: 'Text', text: /No hackathon project/ }))?.text).toBeDefined()
  expect(await ui.find({ type: 'Button' })).toBeDefined()
  await ui.unmount()
})
