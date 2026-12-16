import { COMBAT_FEEL } from '../data/actionTuning';

/**
 * 七夜頭目共用的戰鬥流程（純邏輯，設計文件第 6 節）。
 * 每位頭目只是一份 BossDefinition：生命、階段門檻、招式表與每招的預警時間。
 * 共通規則：
 * - 每一招都有預警，最短 COMBAT_FEEL.minimumTelegraphMs。
 * - 第二階段（可設定）長出夜殼，舉燈照滿 shellBreakMs 才碎；碎後僵直、兩倍傷害。
 * - 第三階段的大招之後會跪下喘息，給玩家輸出空檔。
 * - 第一階段的傷害停在第二階段門檻，不讓一擊跳過夜殼。
 */
export type BossAttack = 'slam' | 'rockfall' | 'mistWave' | 'charge' | 'volley';
export type BossMode = 'dormant' | 'awakening' | 'idle' | 'windup' | 'recover' | 'kneel' | 'stagger' | 'roar' | 'defeated';
export type Phase = 1 | 2 | 3;
type PerPhase = readonly [number, number, number];

export interface BossAttackSpec {
  windupMs: PerPhase;
  damage: PerPhase;
  /** 落石／彈幕的數量；其他招式填 1 */
  count: PerPhase;
  /** 震地的範圍（px）；其他招式填 0 */
  reach: number;
}

export interface BossDefinition {
  id: string;
  name: string;
  maxHealth: number;
  phaseTwoAt: number;
  phaseThreeAt: number;
  awakeningMs: number;
  roarMs: number;
  kneelMs: number;
  shellBreakMs: number;
  shellRegrowMs: number;
  /** 第二階段是否長出夜殼 */
  shellInPhaseTwo: boolean;
  idleGapMs: PerPhase;
  recoverMs: number;
  attacks: Partial<Record<BossAttack, BossAttackSpec>>;
  patterns: readonly [readonly BossAttack[], readonly BossAttack[], readonly BossAttack[]];
  /** 第三階段用完會跪下的招式 */
  bigMoves: readonly BossAttack[];
}

export interface BossState {
  mode: BossMode;
  modeEndsAt: number;
  health: number;
  phase: Phase;
  patternIndex: number;
  attack: BossAttack | null;
  shellIntact: boolean;
  shellExposureMs: number;
  shellRegrowAt: number;
  vulnerableUntil: number;
}

export type BossEvent =
  | { type: 'awakened' }
  | { type: 'telegraph'; attack: BossAttack; durationMs: number; count: number }
  | { type: 'strike'; attack: BossAttack; damage: number; reach: number; count: number }
  | { type: 'kneel'; durationMs: number }
  | { type: 'phase'; phase: 2 | 3 }
  | { type: 'shellGrown' }
  | { type: 'shellBroken' }
  | { type: 'defeated' };

export function createBoss(def: BossDefinition): BossState {
  return {
    mode: 'dormant', modeEndsAt: 0, health: def.maxHealth, phase: 1, patternIndex: 0,
    attack: null, shellIntact: false, shellExposureMs: 0, shellRegrowAt: 0, vulnerableUntil: 0,
  };
}

export function bossPhaseForHealth(def: BossDefinition, health: number): Phase {
  const ratio = health / def.maxHealth;
  if (ratio <= def.phaseThreeAt) return 3;
  if (ratio <= def.phaseTwoAt) return 2;
  return 1;
}

export function awakenNightBoss(def: BossDefinition, state: BossState, now: number): BossState {
  return state.mode === 'dormant' ? { ...state, mode: 'awakening', modeEndsAt: now + def.awakeningMs } : state;
}

function specFor(def: BossDefinition, attack: BossAttack): BossAttackSpec {
  const spec = def.attacks[attack];
  if (!spec) throw new Error(`${def.id} has no spec for ${attack}`);
  return spec;
}

export function bossWindupMs(def: BossDefinition, attack: BossAttack, phase: Phase) {
  return Math.max(COMBAT_FEEL.minimumTelegraphMs, specFor(def, attack).windupMs[phase - 1]);
}

export function stepNightBoss(def: BossDefinition, state: BossState, now: number): { state: BossState; events: BossEvent[] } {
  const events: BossEvent[] = [];
  let next = state;
  if (next.mode === 'dormant' || next.mode === 'defeated') return { state: next, events };

  if (def.shellInPhaseTwo && next.phase === 2 && !next.shellIntact && next.shellRegrowAt > 0
    && now >= next.shellRegrowAt && next.mode !== 'stagger') {
    next = { ...next, shellIntact: true, shellExposureMs: 0, shellRegrowAt: 0 };
    events.push({ type: 'shellGrown' });
  }

  if (now < next.modeEndsAt) return { state: next, events };

  switch (next.mode) {
    case 'awakening':
      events.push({ type: 'awakened' });
      next = { ...next, mode: 'idle', modeEndsAt: now + 600 };
      break;
    case 'roar':
    case 'stagger':
    case 'kneel':
    case 'recover':
      next = { ...next, mode: 'idle', modeEndsAt: now + def.idleGapMs[next.phase - 1] };
      break;
    case 'idle': {
      const pattern = def.patterns[next.phase - 1];
      const attack = pattern[next.patternIndex % pattern.length];
      const durationMs = bossWindupMs(def, attack, next.phase);
      const count = specFor(def, attack).count[next.phase - 1];
      events.push({ type: 'telegraph', attack, durationMs, count });
      next = { ...next, mode: 'windup', modeEndsAt: now + durationMs, attack, patternIndex: next.patternIndex + 1 };
      break;
    }
    case 'windup': {
      const attack = next.attack ?? def.patterns[0][0];
      const spec = specFor(def, attack);
      events.push({
        type: 'strike', attack, damage: spec.damage[next.phase - 1], reach: spec.reach, count: spec.count[next.phase - 1],
      });
      if (next.phase === 3 && def.bigMoves.includes(attack)) {
        events.push({ type: 'kneel', durationMs: def.kneelMs });
        next = { ...next, mode: 'kneel', modeEndsAt: now + def.recoverMs + def.kneelMs, attack: null };
      } else {
        next = { ...next, mode: 'recover', modeEndsAt: now + def.recoverMs, attack: null };
      }
      break;
    }
    default:
      break;
  }
  return { state: next, events };
}

export interface BossDamageResult {
  state: BossState;
  dealt: number;
  blockedByShell: boolean;
  events: BossEvent[];
}

export function damageNightBoss(def: BossDefinition, state: BossState, amount: number, now: number): BossDamageResult {
  if (state.mode === 'defeated' || state.mode === 'dormant' || state.mode === 'awakening'
    || !Number.isFinite(amount) || amount <= 0) {
    return { state, dealt: 0, blockedByShell: false, events: [] };
  }
  if (state.shellIntact) return { state, dealt: 0, blockedByShell: true, events: [] };
  const multiplier = now < state.vulnerableUntil ? COMBAT_FEEL.shellBreakDamageMultiplier : 1;
  let dealt = Math.round(amount * multiplier);
  const phaseTwoHealth = Math.round(def.maxHealth * def.phaseTwoAt);
  if (state.phase === 1 && state.health - dealt < phaseTwoHealth) dealt = state.health - phaseTwoHealth;
  const health = Math.max(0, state.health - dealt);
  const events: BossEvent[] = [];
  let next: BossState = { ...state, health };

  if (health === 0) {
    events.push({ type: 'defeated' });
    return { state: { ...next, mode: 'defeated', attack: null, shellIntact: false }, dealt, blockedByShell: false, events };
  }

  const phase = bossPhaseForHealth(def, health);
  if (phase !== state.phase) {
    events.push({ type: 'phase', phase: phase as 2 | 3 });
    next = {
      ...next, phase, patternIndex: 0, attack: null, mode: 'roar', modeEndsAt: now + def.roarMs, vulnerableUntil: 0,
    };
    if (phase === 2 && def.shellInPhaseTwo) {
      next = { ...next, shellIntact: true, shellExposureMs: 0, shellRegrowAt: 0 };
      events.push({ type: 'shellGrown' });
    } else {
      next = { ...next, shellIntact: false, shellRegrowAt: 0 };
    }
  }
  return { state: next, dealt, blockedByShell: false, events };
}

/** 舉燈照夜殼累積時間，滿 shellBreakMs 碎殼 */
export function exposeNightBossShell(def: BossDefinition, state: BossState, lit: boolean, deltaMs: number, now: number) {
  if (!state.shellIntact || state.mode === 'defeated') {
    return { state, broke: false, progress: 0 };
  }
  const exposure = lit ? Math.min(def.shellBreakMs, state.shellExposureMs + Math.min(deltaMs, 100)) : 0;
  if (exposure < def.shellBreakMs) {
    return { state: { ...state, shellExposureMs: exposure }, broke: false, progress: exposure / def.shellBreakMs };
  }
  return {
    state: {
      ...state,
      shellIntact: false,
      shellExposureMs: 0,
      mode: 'stagger' as const,
      attack: null,
      modeEndsAt: now + COMBAT_FEEL.shellBreakStaggerMs,
      vulnerableUntil: now + COMBAT_FEEL.shellBreakStaggerMs,
      shellRegrowAt: now + COMBAT_FEEL.shellBreakStaggerMs + def.shellRegrowMs,
    },
    broke: true,
    progress: 1,
  };
}

/** 震地是否打中：只打地面上的人 */
export function groundSlamHits(bossX: number, playerX: number, playerGrounded: boolean, reach: number) {
  return playerGrounded && Math.abs(playerX - bossX) <= reach;
}

/** 衝撞是否打中：衝撞路徑上、而且沒有跳起來（腳離地超過 70px 就算閃過） */
export function chargeHits(fromX: number, toX: number, playerX: number, playerHeightAboveGround: number) {
  const left = Math.min(fromX, toX);
  const right = Math.max(fromX, toX);
  return playerX >= left - 60 && playerX <= right + 60 && playerHeightAboveGround < 70;
}

/** 彈幕：在競技場內平均散開的落點，第一發瞄準玩家 */
export function volleyTargets(count: number, playerX: number, arenaLeft: number, arenaRight: number) {
  const targets = [Math.min(arenaRight - 60, Math.max(arenaLeft + 60, playerX))];
  const span = arenaRight - arenaLeft - 120;
  for (let i = 1; i < count; i += 1) {
    const offset = ((i % 2 === 0 ? 1 : -1) * Math.ceil(i / 2) * span) / (count + 1);
    const x = targets[0] + offset;
    targets.push(Math.min(arenaRight - 60, Math.max(arenaLeft + 60, x)));
  }
  return targets;
}
