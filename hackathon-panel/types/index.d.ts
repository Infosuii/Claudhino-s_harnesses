export type Task = {
  id: string
  owner: string
  status: string
  deps: string
  ref: string
  /** todo, unclaimed, and every dependency done */
  isReady: boolean
}

export type Phase = 'none' | 'build' | 'polish' | 'freeze' | 'over'

export type Snap = {
  /** the project folder that holds .hackathon/, or null when none was found */
  root: string | null
  /** this clone's handle (.hackathon/.me), '' before hk init */
  me: string
  minsLeft: number | null
  phase: Phase
  isAuto: boolean
  isNight: boolean
  nightUntil: string
  solo: string
  isFullBuild: boolean
  isPaused: boolean
  demo: 'green' | 'red' | 'none'
  hasPitch: boolean
  hasDesignTask: boolean
  isDesignLocked: boolean
  tasks: Task[]
  log: string[]
}

declare module 'claude-code' {
  interface PluginState {
    'hackathon-panel': { snap: Shaped<Snap>; note: Shaped<string> }
  }
}
