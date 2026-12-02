import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { Snap } from '../types'
import { buildSnap, clockText, modeActions, modeText, nextActions, taskActions } from './board'
import type { Action, Files } from './board'

const PANE = 'hackathon-panel'
const TITLE = 'Hackathon'
const EVERY_MS = 5000

const EMPTY: Snap = {
  root: null, me: '', minsLeft: null, phase: 'none', isAuto: false, isNight: false, nightUntil: '', solo: '',
  isFullBuild: false, isPaused: false, demo: 'none', hasPitch: false, hasDesignTask: false, isDesignLocked: false,
  tasks: [], log: [],
}
// Change a tag when that value's fields change: it declines what an earlier version stored.
const snap = atom({ plugin: 'hackathon-panel', key: 'snap' } as const, EMPTY, { shape: 'snap-1' })
const note = atom({ plugin: 'hackathon-panel', key: 'note' } as const, '', { shape: 'note-1' })

type Dollar = EngineInterface

// Module variables start over on a reload; session.start runs again then and refills them.
let cwd = ''
let root: string | null = null
let lastJson = ''
let isBusy = false
let ticks = 0

async function text($: Dollar, p: string) {
  try { const t = await $.fs.read(p); return typeof t === 'string' ? t : '' } catch { return '' }
}
async function exists($: Dollar, p: string) { try { return await $.fs.exists(p) } catch { return false } }

async function findRoot($: Dollar): Promise<string | null> {
  try {
    const r = await $.process.run(['git', 'rev-parse', '--show-toplevel'], { cwd, timeoutMs: 5000 })
    const top = r.stdout.trim()
    if (r.exitCode === 0 && top && await exists($, `${top}/.hackathon/PLAN.md`)) return top
  } catch {}
  if (await exists($, `${cwd}/.hackathon/PLAN.md`)) return cwd
  try {   // a folder that holds the project (a workspace, or the parent of a clone)
    for (const en of (await $.fs.list(cwd)).slice(0, 40))
      if (en.kind === 'dir' && !en.name.startsWith('.') && await exists($, `${cwd}/${en.name}/.hackathon/PLAN.md`)) return `${cwd}/${en.name}`
  } catch {}
  return null
}

async function refresh($: Dollar) {
  if (isBusy) return
  isBusy = true
  try {
    if (!root || ticks++ % 12 === 0) root = await findRoot($)
    let s = EMPTY
    if (root) {
      const H = `${root}/.hackathon`, S = `${H}/state`
      const f: Files = {
        me: await text($, `${H}/.me`), deadline: await text($, `${H}/deadline`), plan: await text($, `${H}/PLAN.md`),
        design: await text($, `${H}/DESIGN.md`), board: await text($, `${S}/BOARD.md`), mode: await text($, `${S}/MODE.md`),
        log: await text($, `${S}/LOG.md`), autoLocal: await text($, `${H}/.auto`), demoLocal: await text($, `${H}/.demofirst`),
        isPaused: (await exists($, `${H}/.paused`)) || (await exists($, `${H}/.off`)),
      }
      s = buildSnap(root, f, Date.now())
    }
    const j = JSON.stringify(s)
    if (j !== lastJson) { lastJson = j; await update($, snap, () => s) }   // only a change redraws
  } finally { isBusy = false }
}

async function act($: Dollar, a: Action, surface?: string) {
  if (a.kind === 'prompt') {
    // A mod can't submit "/..." as a prompt; it runs the command as if the person typed it, queued until the session is idle.
    const [command = '', ...rest] = a.text.slice(1).split(' ')
    const msg = await $.command.run({ command, args: rest.join(' ') })
      .then(() => `queued ${a.text}`)
      .catch((err: unknown) => `couldn't run ${a.text} (is the hackathon plugin enabled?): ${String(err).slice(0, 120)}`)
    await update($, note, () => msg)
    return
  }
  if (a.kind === 'copy') {
    const r = await $.ui.copy({ text: a.text, surface: surface as never }).catch(() => ({ isCopied: false }))
    const msg = r.isCopied ? `Copied. Paste it into your own terminal (hk only lets humans switch this on): ${a.text}` : `Run this in your own terminal: ${a.text}`
    $.ui.toast(msg)
    await update($, note, () => msg)
    return
  }
  if (!root) return
  await update($, note, () => `running hk ${a.args.join(' ')}…`)
  const r = await $.process.run(['bash', `${root}/.hackathon/bin/hk`, ...a.args], { cwd: root, timeoutMs: 60000 })
    .catch((err: unknown) => ({ exitCode: 1, stdout: '', stderr: String(err) }))
  const out = (r.stdout || r.stderr).trim().split('\n').slice(0, 6).join('\n')
  await update($, note, () => `hk ${a.args.join(' ')}${r.exitCode ? ` (exit ${r.exitCode})` : ''}: ${out || 'done'}`)
  lastJson = ''
  await refresh($)
}


export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    cwd = e.cwd
    await $.command.register({ name: 'hackathon-panel', description: 'Show the hackathon harness panel: clock, board, feed and next-step buttons' })
    await refresh($)
    $.clock.every(EVERY_MS, () => refresh($))
    if (root) void $.ui.open({ id: PANE, title: TITLE })
    return next(e)
  })

  on('command.run', { command: 'hackathon-panel' }, async $ => {
    lastJson = ''
    await refresh($)
    await $.ui.open({ id: PANE, title: TITLE })
    return { text: root ? `Hackathon panel opened (${root}).` : 'Hackathon panel opened: no hackathon project found here yet.' }
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text, Button } = $.ui.resolve(e)
    const s = await read($, snap)
    const msg = await read($, note)
    const cols = Math.max(20, e.props?.bodyColumns ?? 60)
    const cut = (t: string) => (t.length > cols ? t.slice(0, cols - 1) + '…' : t)
    const btn = (a: Action) => (
      <Button key={a.key} label={a.label} variant={a.isPrimary ? 'primary' : undefined} onPress={(p: { surface?: string }) => act($, a, p?.surface)} />
    )

    if (!s.root) return (
      <Box flexDirection="column" gap={1}>
        <Text bold>Hackathon harness</Text>
        <Text dimColor>No hackathon project found in this folder or the ones inside it.</Text>
        <Box flexDirection="row">{btn({ key: 'setup-here', label: 'Set up here', kind: 'prompt', text: '/hackathon:setup', isPrimary: true })}</Box>
      </Box>
    )

    const open = s.tasks.filter(t => t.status !== 'done')
    const done = s.tasks.length - open.length
    const next = nextActions(s)
    const mine = '@' + s.me

    return (
      <Box flexDirection="column" gap={1}>
        <Box flexDirection="column">
          <Text bold color={s.phase === 'freeze' || s.phase === 'over' ? 'error' : s.phase === 'polish' ? 'warning' : undefined}>{clockText(s)}</Text>
          <Text dimColor>{cut(modeText(s) || 'not joined yet')}</Text>
        </Box>

        {next.length > 0 && (
          <Box flexDirection="column">
            <Text bold>Next</Text>
            <Box flexDirection="row" flexWrap="wrap" gap={1}>{next.map(btn)}</Box>
          </Box>
        )}

        <Box flexDirection="column">
          <Box flexDirection="row" flexWrap="wrap" columnGap={1}>
            <Text bold>Board <Text dimColor>{open.length} open · {done} done · whole team</Text></Text>
            {btn({ key: 'refresh', label: 'Refresh', kind: 'hk', args: ['sync'] })}
          </Box>
          {s.tasks.length === 0 && <Text dimColor>No tasks yet.</Text>}
          {open.slice(0, 12).map(t => {
            const acts = taskActions(s, t)
            const who = t.owner === '-' ? (t.isReady ? 'ready' : `after ${t.deps}`) : t.owner
            return (
              <Box key={`row:${t.id}`} flexDirection="row" flexWrap="wrap" columnGap={1}>
                <Text color={t.owner === mine ? 'claude' : undefined}>{cut(`${t.id}  ${t.status}  ${who}`)}</Text>
                {acts.map(btn)}
              </Box>
            )
          })}
          {open.length > 12 && <Text dimColor>+{open.length - 12} more (hk board)</Text>}
        </Box>

        <Box flexDirection="column">
          <Text bold>Team feed</Text>
          {s.log.length === 0 && <Text dimColor>Quiet so far.</Text>}
          {s.log.map(l => <Text color={l.includes(mine + ' ') || l.includes(mine + ':') ? 'warning' : undefined} dimColor={!l.includes(mine)}>{cut(l)}</Text>)}
        </Box>

        {modeActions(s).length > 0 && (
          <Box flexDirection="column">
            <Text bold>Modes</Text>
            <Box flexDirection="row" flexWrap="wrap" gap={1}>{modeActions(s).map(btn)}</Box>
          </Box>
        )}

        {msg !== '' && <Text dimColor>{msg}</Text>}
      </Box>
    )
  })
}
