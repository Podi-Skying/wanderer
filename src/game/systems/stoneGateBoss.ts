import {
  awakenNightBoss, bossPhaseForHealth, createBoss, damageNightBoss, exposeNightBossShell, groundSlamHits, stepNightBoss,
  type BossAttack, type BossDefinition, type BossState,
} from './bossBrain';

export type { BossAttack, BossDamageResult, BossEvent, BossMode, BossState } from './bossBrain';

/**
 * 第 1 夜頭目「石門守像」（設計文件第 6 節）。
 * 第一階段 100%–60%：門柱拳擊（地面裂紋光預警）、拱頂落石（地上先有影子）。
 * 第二階段 60%–30%：門心長出夜殼，舉燈照 1.2 秒才碎，碎後僵直 3 秒、兩倍傷害；加入橫掃全場的霧波。
 * 第三階段 30% 以下：落石變多，每次大招後跪下喘息 1.5 秒。
 * 實際流程在 bossBrain.ts，這裡只保留數值與舊的函式名。
 */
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
  slamWindupMs: [560, 500, 460] as readonly number[],
  slamDamage: [18, 18, 22] as readonly number[],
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

export const STONE_GATE_BOSS: BossDefinition = {
  id: 'stone-gate-sentinel',
  name: '石門守像',
  maxHealth: STONE_GATE.maxHealth,
  phaseTwoAt: STONE_GATE.phaseTwoAt,
  phaseThreeAt: STONE_GATE.phaseThreeAt,
  awakeningMs: STONE_GATE.awakeningMs,
  roarMs: STONE_GATE.roarMs,
  kneelMs: STONE_GATE.kneelMs,
  shellBreakMs: STONE_GATE.shellBreakMs,
  shellRegrowMs: STONE_GATE.shellRegrowMs,
  shellInPhaseTwo: true,
  idleGapMs: [1_100, 900, 750],
  recoverMs: STONE_GATE.recoverMs,
  attacks: {
    slam: { windupMs: [560, 500, 460], damage: [18, 18, 22], count: [1, 1, 1], reach: STONE_GATE.slamReach },
    rockfall: { windupMs: [750, 750, 750], damage: [15, 15, 15], count: [3, 3, 5], reach: 0 },
    mistWave: { windupMs: [650, 650, 650], damage: [18, 18, 18], count: [1, 1, 1], reach: 0 },
  },
  patterns: [
    ['slam', 'rockfall', 'slam', 'rockfall'],
    ['slam', 'mistWave', 'rockfall'],
    ['rockfall', 'slam', 'mistWave'],
  ],
  bigMoves: ['slam', 'mistWave'],
};

export const createStoneGateBoss = () => createBoss(STONE_GATE_BOSS);
export const phaseForHealth = (health: number) => bossPhaseForHealth(STONE_GATE_BOSS, health);
export const awakenBoss = (state: BossState, now: number) => awakenNightBoss(STONE_GATE_BOSS, state, now);
export const stepBoss = (state: BossState, now: number) => stepNightBoss(STONE_GATE_BOSS, state, now);
export const damageBoss = (state: BossState, amount: number, now: number) => damageNightBoss(STONE_GATE_BOSS, state, amount, now);
export const exposeBossShell = (state: BossState, lit: boolean, deltaMs: number, now: number) =>
  exposeNightBossShell(STONE_GATE_BOSS, state, lit, deltaMs, now);

/** 主角在攻擊判定時是否被打中（純幾何，方便測試） */
export function slamHits(bossX: number, playerX: number, playerGrounded: boolean, reach: number = STONE_GATE.slamReach) {
  return groundSlamHits(bossX, playerX, playerGrounded, reach);
}
