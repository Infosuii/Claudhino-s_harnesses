// Pure helpers: the harness's files in, what the panel shows and offers out. No `$` here, so tests can feed text.
import type { Phase, Snap, Task } from '../types'

/** The files the panel reads, as text ('' when missing). */
export type Files = {
  me: string
  deadline: string
  plan: string
  design: string
  board: string
  mode: string
  log: string
  autoLocal: string
  demoLocal: string
  isPaused: boolean
}

export type Action =
  | { key: string; label: string; kind: 'prompt'; text: string; isPrimary?: boolean }
  | { key: string; label: string; kind: 'hk'; args: string[]; isPrimary?: boolean }
  | { key: string; label: string; kind: 'copy'; text: string; isPrimary?: boolean }

/** A markdown table -> one object per row, keyed by the header cells. */
export function parseTable(md: string): Record<string, string>[] {
  const lines = md.split('\n').map(l => l.trim()).filter(l => l.startsWith('|'))
  if (lines.length < 2) return []
  const cells = (l: string) => l.replace(/^\|/, '').replace(/\|$/, '').split('|').map(c => c.trim())
  const head = cells(lines[0] ?? '')
  return lines.slice(1)
    .filter(l => !/^\|[\s:|-]+\|?$/.test(l))
    .map(l => {
      const c = cells(l), row: Record<string, string> = {}
      head.forEach((h, i) => { row[h] = c[i] ?? '' })
      return row
    })
}

/** `.hackathon/deadline` (local time YYYY-MM-DDTHH:MM) -> minutes left, or null. */
export function minsLeftFrom(deadline: string, nowMs: number): number | null {
  const m = deadline.trim().match(/^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/)
  if (!m) return null
  const [, y, mo, d, h, mi] = m.map(Number) as number[]
  const t = new Date(y ?? 0, (mo ?? 1) - 1, d ?? 1, h ?? 0, mi ?? 0).getTime()
  return Number.isFinite(t) ? Math.floor((t - nowMs) / 60000) : null
}

export function phaseOf(mins: number | null, polishAt: number, freezeAt: number): Phase {
  if (mins === null) return 'none'
  if (mins <= 0) return 'over'
  if (mins <= freezeAt) return 'freeze'
  if (mins <= polishAt) return 'polish'
  return 'build'
}

const hm = (epochS: number) => {
  const d = new Date(epochS * 1000)
  return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`
}

export function buildSnap(root: string | null, f: Files, nowMs: number): Snap {
  const mode: Record<string, string> = {}
  for (const r of parseTable(f.mode)) if (r.id) mode[r.id] = r.value ?? ''
  const g = (r: Record<string, string>, k: string) => r[k] ?? ''
  const num = (k: string, d: number) => { const n = Number(mode[k]); return Number.isFinite(n) && mode[k] !== '' && mode[k] !== '-' ? n : d }
  const nowS = Math.floor(nowMs / 1000)

  const rows = parseTable(f.board).filter(r => g(r, 'id') && g(r, 'id') !== 'id')
  const status: Record<string, string> = {}
  for (const r of rows) status[g(r, 'id')] = g(r, 'status')
  const tasks: Task[] = rows.map(r => {
    const deps = g(r, 'deps').trim() || '-'
    const depList = deps.split(',').map(d => d.trim()).filter(d => d && d !== '-')
    const st = g(r, 'status') || 'todo', owner = g(r, 'owner') || '-'
    return {
      id: g(r, 'id'), owner, status: st, deps, ref: g(r, 'ref'),
      isReady: st === 'todo' && owner === '-' && depList.every(d => status[d] === 'done'),
    }
  })

  const until = num('auto_until', 0)
  const autoLocalOff = /^off\b/.test(f.autoLocal.trim())
  const isAuto = !autoLocalOff && mode.auto === 'on' && (until === 0 || until > nowS)
  const isNight = mode.night === 'on'
  const mins = minsLeftFrom(f.deadline, nowMs)
  const demoLine = f.log.split('\n').filter(l => / DEMO (GREEN|RED)/.test(l)).pop() ?? ''
  const pitch = (f.plan.match(/^- *One-line pitch:(.*)$/m)?.[1] ?? '').trim()
  const design = tasks.find(t => t.id === 't1-design')

  return {
    root,
    me: f.me.trim(),
    minsLeft: mins,
    phase: phaseOf(mins, num('polish_at', 240), num('freeze_at', 60)),
    isAuto,
    isNight,
    nightUntil: isNight && num('night_until', 0) ? hm(num('night_until', 0)) : '',
    solo: mode.solo && mode.solo !== '-' ? mode.solo : '',
    isFullBuild: (f.demoLocal.trim() || mode.demo_first || 'on') === 'off',
    isPaused: f.isPaused,
    demo: / DEMO GREEN/.test(demoLine) ? 'green' : / DEMO RED/.test(demoLine) ? 'red' : 'none',
    hasPitch: pitch !== '',
    hasDesignTask: !!design && design.status !== 'done',
    isDesignLocked: /Status:\s*LOCKED/i.test(f.design),
    tasks,
    log: f.log.split('\n').map(l => l.trim()).filter(Boolean).slice(-8),
  }
}

const slash = (key: string, label: string, text: string, isPrimary = false): Action => ({ key, label, kind: 'prompt', text, isPrimary })

/** The few things worth doing next, the first of them the main one. */
export function nextActions(s: Snap): Action[] {
  if (!s.root) return []
  if (!s.me) return [slash('setup', 'Set up the harness', '/hackathon:setup', true)]
  if (s.isPaused) return [{ key: 'resume', label: 'Resume the harness', kind: 'hk', args: ['resume'], isPrimary: true }]
  if (!s.hasPitch) return [slash('kickoff', 'Kickoff: ideas and plan', '/hackathon:kickoff', true), slash('research', 'Research the event', '/hackathon:research')]
  if (s.phase === 'over') return [slash('postmortem', 'Postmortem', '/hackathon:postmortem', true)]
  if (s.phase === 'freeze') return [slash('ship', 'Ship it', '/hackathon:ship', true), slash('pitch', 'Write the pitch', '/hackathon:pitch'), slash('demo', 'Demo check', '/hackathon:demo-check')]

  const out: Action[] = []
  const mine = s.tasks.find(t => t.owner === '@' + s.me && t.status === 'doing')
  const ready = s.tasks.find(t => t.isReady)
  if (s.hasDesignTask && !s.isDesignLocked && (mine?.id === 't1-design' || s.tasks.find(t => t.id === 't1-design')?.isReady))
    out.push(slash('design', 'Lock the design', '/hackathon:design', true))
  else if (mine) out.push(slash('build', `Build ${mine.id}`, '/hackathon:slice', true), slash('handoff', `Hand off ${mine.id}`, `/hackathon:handoff ${mine.id}`))
  else if (ready) out.push({ key: 'claim-next', label: `Claim ${ready.id}`, kind: 'hk', args: ['claim', ready.id], isPrimary: true })
  if (s.phase === 'polish') out.push(slash('cut', 'Cut scope', '/hackathon:cut'))
  out.push(slash('demo', 'Demo check', '/hackathon:demo-check', out.length === 0), slash('sync', 'Sync code', '/hackathon:sync'))
  return out.slice(0, 4)
}

/** Buttons on one board row. */
export function taskActions(s: Snap, t: Task): Action[] {
  if (t.isReady) return [{ key: `claim:${t.id}`, label: 'Claim', kind: 'hk', args: ['claim', t.id] }]
  if (t.owner === '@' + s.me && t.status === 'doing')
    return [slash(`build:${t.id}`, 'Build', '/hackathon:slice'), slash(`handoff:${t.id}`, 'Hand off', `/hackathon:handoff ${t.id}`)]
  return []
}

/** Mode switches. Turning autonomous mode or the night shift ON is for humans in their own terminal (hk refuses it inside Claude Code): those copy the command. */
export function modeActions(s: Snap): Action[] {
  if (!s.root || !s.me) return []
  const out: Action[] = []
  out.push(s.isAuto
    ? { key: 'auto-off', label: 'Stop autonomous', kind: 'hk', args: ['auto', 'off'] }
    : { key: 'auto-on', label: 'Autonomous 2h (copy)', kind: 'copy', text: '.hackathon/bin/hk auto on 2h' })
  if (s.isNight) out.push({ key: 'night-stop', label: 'Stop night shift', kind: 'hk', args: ['night', 'stop'] }, { key: 'night-status', label: 'Night status', kind: 'hk', args: ['night', 'status'] })
  else out.push(slash('night-plan', 'Plan a night shift', '/hackathon:night'), { key: 'night-start', label: 'Start night (copy)', kind: 'copy', text: '.hackathon/bin/hk night start --until 07:00' })
  out.push(s.isPaused
    ? { key: 'resume', label: 'Resume harness', kind: 'hk', args: ['resume'] }
    : { key: 'pause', label: 'Pause harness', kind: 'hk', args: ['pause'] })
  return out
}

export function clockText(s: Snap): string {
  if (s.minsLeft === null) return 'no deadline set'
  if (s.minsLeft <= 0) return 'deadline passed'
  const h = Math.floor(s.minsLeft / 60), m = s.minsLeft % 60
  return `${h}h${String(m).padStart(2, '0')}m left · ${s.phase === 'build' ? 'building' : s.phase === 'polish' ? 'POLISH' : 'FEATURE FREEZE'}`
}

export function modeText(s: Snap): string {
  const f: string[] = []
  if (s.me) f.push('@' + s.me)
  if (s.isPaused) f.push('PAUSED')
  if (s.solo) f.push('SOLO ' + s.solo)
  if (s.isNight) f.push('NIGHT' + (s.nightUntil ? ' → ' + s.nightUntil : ''))
  else if (s.isAuto) f.push('AUTO')
  if (s.isFullBuild) f.push('full build')
  if (s.demo !== 'none') f.push(s.demo === 'green' ? 'demo GREEN' : 'demo RED')
  return f.join(' · ')
}
