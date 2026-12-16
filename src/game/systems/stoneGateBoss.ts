import { COMBAT_FEEL } from '../data/actionTuning';

/**
 * 第 1 夜頭目「石門守像」的戰鬥流程（設計文件第 6 節，純邏輯）。
 * 第一階段 100%–60%：門柱拳擊（地面裂紋光預警）、拱頂落石（地上先有影子）。
 * 第二階段 60%–30%：門心長出夜殼，舉燈照 1.2 秒才碎，碎後僵直 3 秒、兩倍傷害；加入橫掃全場的霧波。
 * 第三階段 30% 以下：落石變多，每次大招後跪下喘息 1.5 秒。
 */
export type BossAttack = 'slam' | 'rockfall' | 'mistWave';
export type BossMode = 'dormant' | 'awakening' | 'idle' | 'windup' | 'recover' | 'kneel' | 'stagger' | 'roar' | 'defeated';

export const STONE_GATE = {
  maxHealth: 450,
  phaseTwoAt: 0.6,
  phaseThreeAt: 0.3,
  awakeningMs: 1_600,
  roarMs: 1_100,
  kneelMs: 1_500,
  shellBreakMs: 1_200,
  shellRegrowMs: 5_000,
  idleGapMs: [1_100, 900, 750] as readonly number[],
  slamWindupMs: [500, 450, 400] as readonly number[],
  slamDamage: [20, 20, 25] as readonly number[],
  slamReach: 360,
  rockfallWindupMs: 750,
  rockfallCount: [3, 3, 5] as readonly number[],
  rockDamage: 15,
  mistWaveWindupMs: 650,
  mistWaveDamage: 18,
  recoverMs: 700,
  patterns: [
    ['slam', 'rockfall', 'slam', 'rockfall'],
    ['slam', 'mistWave', 'rockfall'],
    ['rockfall', 'slam', 'mistWave'],
  ] as readonly (readonly BossAttack[])[],
} as const;

export interface BossState {
  mode: BossMode;
  modeEndsAt: number;
  health: number;
  phase: 1 | 2 | 3;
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

export function createStoneGateBoss(): BossState {
  return {
    mode: 'dormant', modeEndsAt: 0, health: STONE_GATE.maxHealth, phase: 1, patternIndex: 0,
    attack: null, shellIntact: false, shellExposureMs: 0, shellRegrowAt: 0, vulnerableUntil: 0,
  };
}

export function phaseForHealth(health: number): 1 | 2 | 3 {
  const ratio = health / STONE_GATE.maxHealth;
  if (ratio <= STONE_GATE.phaseThreeAt) return 3;
  if (ratio <= STONE_GATE.phaseTwoAt) return 2;
  return 1;
}

export function awakenBoss(state: BossState, now: number): BossState {
  return state.mode === 'dormant' ? { ...state, mode: 'awakening', modeEndsAt: now + STONE_GATE.awakeningMs } : state;
}

function windupFor(attack: BossAttack, phase: 1 | 2 | 3) {
  const raw = attack === 'slam' ? STONE_GATE.slamWindupMs[phase - 1]
    : attack === 'rockfall' ? STONE_GATE.rockfallWindupMs : STONE_GATE.mistWaveWindupMs;
  return Math.max(COMBAT_FEEL.minimumTelegraphMs, raw);
}

function countFor(attack: BossAttack, phase: 1 | 2 | 3) {
  return attack === 'rockfall' ? STONE_GATE.rockfallCount[phase - 1] : 1;
}

/** 第三階段的「大招」：之後會跪下喘息 */
function isBigMove(attack: BossAttack) {
  return attack === 'slam' || attack === 'mistWave';
}

export function stepBoss(state: BossState, now: number): { state: BossState; events: BossEvent[] } {
  const events: BossEvent[] = [];
  let next = state;
  if (next.mode === 'dormant' || next.mode === 'defeated') return { state: next, events };

  if (next.phase === 2 && !next.shellIntact && next.shellRegrowAt > 0 && now >= next.shellRegrowAt
    && next.mode !== 'stagger') {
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
      next = { ...next, mode: 'idle', modeEndsAt: now + STONE_GATE.idleGapMs[next.phase - 1] };
      break;
    case 'idle': {
      const pattern = STONE_GATE.patterns[next.phase - 1];
      const attack = pattern[next.patternIndex % pattern.length];
      const durationMs = windupFor(attack, next.phase);
      const count = countFor(attack, next.phase);
      events.push({ type: 'telegraph', attack, durationMs, count });
      next = { ...next, mode: 'windup', modeEndsAt: now + durationMs, attack, patternIndex: next.patternIndex + 1 };
      break;
    }
    case 'windup': {
      const attack = next.attack ?? 'slam';
      const damage = attack === 'slam' ? STONE_GATE.slamDamage[next.phase - 1]
        : attack === 'rockfall' ? STONE_GATE.rockDamage : STONE_GATE.mistWaveDamage;
      events.push({
        type: 'strike', attack, damage,
        reach: attack === 'slam' ? STONE_GATE.slamReach : 0,
        count: countFor(attack, next.phase),
      });
      if (next.phase === 3 && isBigMove(attack)) {
        events.push({ type: 'kneel', durationMs: STONE_GATE.kneelMs });
        next = { ...next, mode: 'kneel', modeEndsAt: now + STONE_GATE.recoverMs + STONE_GATE.kneelMs, attack: null };
      } else {
        next = { ...next, mode: 'recover', modeEndsAt: now + STONE_GATE.recoverMs, attack: null };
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

export function damageBoss(state: BossState, amount: number, now: number): BossDamageResult {
  if (state.mode === 'defeated' || state.mode === 'dormant' || state.mode === 'awakening'
    || !Number.isFinite(amount) || amount <= 0) {
    return { state, dealt: 0, blockedByShell: false, events: [] };
  }
  if (state.shellIntact) return { state, dealt: 0, blockedByShell: true, events: [] };
  const multiplier = now < state.vulnerableUntil ? COMBAT_FEEL.shellBreakDamageMultiplier : 1;
  let dealt = Math.round(amount * multiplier);
  // 不讓一擊跳過第二階段的夜殼：生命停在 60% 門檻
  const phaseTwoHealth = Math.round(STONE_GATE.maxHealth * STONE_GATE.phaseTwoAt);
  if (state.phase === 1 && state.health - dealt < phaseTwoHealth) dealt = state.health - phaseTwoHealth;
  const health = Math.max(0, state.health - dealt);
  const events: BossEvent[] = [];
  let next: BossState = { ...state, health };

  if (health === 0) {
    events.push({ type: 'defeated' });
    return { state: { ...next, mode: 'defeated', attack: null, shellIntact: false }, dealt, blockedByShell: false, events };
  }

  const phase = phaseForHealth(health);
  if (phase !== state.phase) {
    events.push({ type: 'phase', phase: phase as 2 | 3 });
    next = {
      ...next, phase, patternIndex: 0, attack: null, mode: 'roar', modeEndsAt: now + STONE_GATE.roarMs,
      vulnerableUntil: 0,
    };
    if (phase === 2) {
      next = { ...next, shellIntact: true, shellExposureMs: 0, shellRegrowAt: 0 };
      events.push({ type: 'shellGrown' });
    } else {
      next = { ...next, shellIntact: false, shellRegrowAt: 0 };
    }
  }
  return { state: next, dealt, blockedByShell: false, events };
}

/** 第二階段：舉燈照門心累積時間，滿 1.2 秒碎殼 */
export function exposeBossShell(state: BossState, lit: boolean, deltaMs: number, now: number) {
  if (!state.shellIntact || state.mode === 'defeated') {
    return { state, broke: false, progress: 0 };
  }
  const exposure = lit ? Math.min(STONE_GATE.shellBreakMs, state.shellExposureMs + Math.min(deltaMs, 100)) : 0;
  if (exposure < STONE_GATE.shellBreakMs) {
    return { state: { ...state, shellExposureMs: exposure }, broke: false, progress: exposure / STONE_GATE.shellBreakMs };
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
      shellRegrowAt: now + COMBAT_FEEL.shellBreakStaggerMs + STONE_GATE.shellRegrowMs,
    },
    broke: true,
    progress: 1,
  };
}

/** 主角在攻擊判定時是否被打中（純幾何，方便測試） */
export function slamHits(bossX: number, playerX: number, playerGrounded: boolean, reach: number = STONE_GATE.slamReach) {
  return playerGrounded && Math.abs(playerX - bossX) <= reach;
}
