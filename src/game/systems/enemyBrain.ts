import { COMBAT_FEEL } from '../data/actionTuning';

/**
 * 一般敵人的行為（純邏輯）。場景每一幀把「玩家在哪」交給它，
 * 它回傳「想往哪走、速度多少」和這一幀發生的事件（出手、預備開始）。
 */
export type EnemyMode = 'patrol' | 'chase' | 'windup' | 'recover' | 'stagger' | 'dead';

export interface EnemyArchetype {
  id: string;
  name: string;
  maxHealth: number;
  /** 一般移動與追擊速度（px/s） */
  patrolSpeed: number;
  chaseSpeed: number;
  /** 發現玩家的距離 */
  aggroRange: number;
  /** 開始預備出手的距離 */
  attackRange: number;
  /** 實際打中的距離（出手瞬間判定） */
  hitReach: number;
  windupMs: number;
  recoverMs: number;
  attackDamage: number;
  contactDamage: number;
  /** 出手時往前衝的距離（例如撲擊） */
  lungePx: number;
  /** 有沒有夜殼（要舉燈照碎才會受傷） */
  shelled: boolean;
  /** 被一般攻擊打中時的短暫硬直 */
  hitStaggerMs: number;
  lampShards: number;
  starSand: number;
}

export interface EnemyBrain {
  mode: EnemyMode;
  modeEndsAt: number;
  health: number;
  facing: number;
  patrolDirection: number;
  shellIntact: boolean;
  shellExposureMs: number;
  /** 夜殼碎裂後的弱點時間（兩倍傷害） */
  vulnerableUntil: number;
}

export interface EnemyInput {
  now: number;
  deltaMs: number;
  x: number;
  playerX: number;
  playerY: number;
  enemyY: number;
  homeLeft: number;
  homeRight: number;
}

export type EnemyEvent =
  | { type: 'telegraph'; direction: number; durationMs: number }
  | { type: 'strike'; direction: number; reach: number; lungePx: number; damage: number };

export interface EnemyStep {
  brain: EnemyBrain;
  velocityX: number;
  events: EnemyEvent[];
}

export function createEnemyBrain(archetype: EnemyArchetype): EnemyBrain {
  return {
    mode: 'patrol', modeEndsAt: 0, health: archetype.maxHealth, facing: -1, patrolDirection: -1,
    shellIntact: archetype.shelled, shellExposureMs: 0, vulnerableUntil: 0,
  };
}

/** 預備時間不會短於設計下限，玩家一定看得到 */
export function telegraphMs(archetype: EnemyArchetype) {
  return Math.max(COMBAT_FEEL.minimumTelegraphMs, archetype.windupMs);
}

export function stepEnemy(brain: EnemyBrain, archetype: EnemyArchetype, input: EnemyInput): EnemyStep {
  if (brain.mode === 'dead') return { brain, velocityX: 0, events: [] };
  const dx = input.playerX - input.x;
  const distance = Math.abs(dx);
  const sameFloor = Math.abs(input.playerY - input.enemyY) < 150;
  const towardPlayer = Math.sign(dx) || brain.facing;
  const events: EnemyEvent[] = [];
  let next = brain;

  if (next.mode === 'stagger' || next.mode === 'recover') {
    if (input.now < next.modeEndsAt) return { brain: next, velocityX: 0, events };
    next = { ...next, mode: distance <= archetype.aggroRange && sameFloor ? 'chase' : 'patrol' };
  }

  if (next.mode === 'windup') {
    if (input.now < next.modeEndsAt) return { brain: next, velocityX: 0, events };
    events.push({
      type: 'strike', direction: next.facing, reach: archetype.hitReach,
      lungePx: archetype.lungePx, damage: archetype.attackDamage,
    });
    return { brain: { ...next, mode: 'recover', modeEndsAt: input.now + archetype.recoverMs }, velocityX: 0, events };
  }

  if (sameFloor && distance <= archetype.attackRange) {
    const duration = telegraphMs(archetype);
    events.push({ type: 'telegraph', direction: towardPlayer, durationMs: duration });
    return {
      brain: { ...next, mode: 'windup', modeEndsAt: input.now + duration, facing: towardPlayer },
      velocityX: 0,
      events,
    };
  }

  if (sameFloor && distance <= archetype.aggroRange) {
    const atEdge = (towardPlayer < 0 && input.x <= input.homeLeft) || (towardPlayer > 0 && input.x >= input.homeRight);
    return {
      brain: { ...next, mode: 'chase', facing: towardPlayer },
      velocityX: atEdge ? 0 : towardPlayer * archetype.chaseSpeed,
      events,
    };
  }

  let direction = next.patrolDirection;
  if (input.x <= input.homeLeft) direction = 1;
  if (input.x >= input.homeRight) direction = -1;
  return {
    brain: { ...next, mode: 'patrol', patrolDirection: direction, facing: direction },
    velocityX: direction * archetype.patrolSpeed,
    events,
  };
}

export interface DamageResult {
  brain: EnemyBrain;
  dealt: number;
  blockedByShell: boolean;
  killed: boolean;
}

export function damageEnemyBrain(
  brain: EnemyBrain,
  archetype: EnemyArchetype,
  amount: number,
  now: number,
): DamageResult {
  if (brain.mode === 'dead' || !Number.isFinite(amount) || amount <= 0) {
    return { brain, dealt: 0, blockedByShell: false, killed: false };
  }
  if (brain.shellIntact) return { brain, dealt: 0, blockedByShell: true, killed: false };
  const multiplier = now < brain.vulnerableUntil ? COMBAT_FEEL.shellBreakDamageMultiplier : 1;
  const dealt = Math.round(amount * multiplier);
  const health = Math.max(0, brain.health - dealt);
  if (health === 0) {
    return { brain: { ...brain, health, mode: 'dead' }, dealt, blockedByShell: false, killed: true };
  }
  // 預備中的大招不會被輕攻擊打斷（只有夜殼碎裂會），其他狀態吃短硬直
  const interruptible = brain.mode !== 'windup' && brain.mode !== 'stagger';
  return {
    brain: interruptible && archetype.hitStaggerMs > 0
      ? { ...brain, health, mode: 'stagger', modeEndsAt: now + archetype.hitStaggerMs }
      : { ...brain, health },
    dealt,
    blockedByShell: false,
    killed: false,
  };
}

/** 舉燈照著時累積照射時間，滿了就碎殼並進入 3 秒僵直 */
export function exposeShell(
  brain: EnemyBrain,
  lit: boolean,
  deltaMs: number,
  now: number,
  breakAfterMs: number,
): { brain: EnemyBrain; broke: boolean; progress: number } {
  if (!brain.shellIntact || brain.mode === 'dead') return { brain, broke: false, progress: brain.shellIntact ? 0 : 1 };
  const exposure = lit ? Math.min(breakAfterMs, brain.shellExposureMs + Math.min(deltaMs, 100)) : 0;
  if (exposure >= breakAfterMs) {
    return {
      brain: {
        ...brain,
        shellIntact: false,
        shellExposureMs: exposure,
        mode: 'stagger',
        modeEndsAt: now + COMBAT_FEEL.shellBreakStaggerMs,
        vulnerableUntil: now + COMBAT_FEEL.shellBreakStaggerMs,
      },
      broke: true,
      progress: 1,
    };
  }
  return { brain: { ...brain, shellExposureMs: exposure }, broke: false, progress: exposure / breakAfterMs };
}

/** 提燈蛾：會撲向舉起的燈，不舉燈時在原地盤旋 */
export interface MothState {
  x: number;
  y: number;
  homeX: number;
  homeY: number;
  health: number;
}

export function stepMoth(
  moth: MothState,
  target: { x: number; y: number; raised: boolean },
  deltaMs: number,
  now: number,
): MothState {
  const dt = Math.min(deltaMs, 50) / 1_000;
  const dx = target.x - moth.x;
  const dy = target.y - moth.y;
  const distance = Math.hypot(dx, dy);
  const attracted = target.raised && distance < 560;
  if (attracted && distance > 1) {
    const speed = 210;
    return { ...moth, x: moth.x + (dx / distance) * speed * dt, y: moth.y + (dy / distance) * speed * dt };
  }
  // 回到家附近繞小圈
  const orbitX = moth.homeX + Math.cos(now / 600) * 36;
  const orbitY = moth.homeY + Math.sin(now / 430) * 18;
  return { ...moth, x: moth.x + (orbitX - moth.x) * Math.min(1, dt * 2.4), y: moth.y + (orbitY - moth.y) * Math.min(1, dt * 2.4) };
}
