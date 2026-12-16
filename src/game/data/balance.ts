import { ACTION_RULES, COMBAT_FEEL } from './actionTuning';
import { NIGHTS, type NightDefinition } from './nights';

/**
 * 數值平衡表：用簡單模型估算每一夜的頭目戰長度和容錯。
 * 不是精確模擬，是讓調數值的人一眼看出哪一夜偏難或偏簡單。
 */
export const PLAYER_ATTACK_UPTIME = 0.35;

export function comboDps() {
  const swingMs = COMBAT_FEEL.comboWindupMs + COMBAT_FEEL.comboActiveMs + COMBAT_FEEL.comboRecoveryMs;
  const damage = COMBAT_FEEL.comboDamage.reduce((sum, value) => sum + value, 0);
  return damage / ((swingMs * COMBAT_FEEL.comboDamage.length) / 1_000);
}

export interface NightBalanceRow {
  night: number;
  boss: string;
  bossHealth: number;
  /** 只用連擊、35% 時間在攻擊時，頭目戰大約幾秒 */
  estimatedFightSeconds: number;
  /** 頭目最痛的一招，沒升級時打中幾下會倒 */
  hitsToFallPhaseOne: number;
  hitsToFallPhaseThree: number;
  shortestTelegraphMs: number;
  /** 一般敵人最痛的一下，沒升級時打中幾下會倒 */
  enemyHitsToFall: number;
}

export function balanceRow(night: NightDefinition, playerHealth = ACTION_RULES.maxPlayerHealth): NightBalanceRow {
  const def = night.boss.def;
  const specs = Object.values(def.attacks).filter((spec): spec is NonNullable<typeof spec> => Boolean(spec));
  const hardest = (phase: 0 | 1 | 2) => Math.max(...specs.map((spec) => spec.damage[phase]));
  const enemyHardest = Math.max(...night.enemies.map((enemy) => enemy.archetype.attackDamage));
  return {
    night: night.index + 1,
    boss: def.name,
    bossHealth: def.maxHealth,
    estimatedFightSeconds: Math.round(def.maxHealth / (comboDps() * PLAYER_ATTACK_UPTIME)),
    hitsToFallPhaseOne: Math.ceil(playerHealth / hardest(0)),
    hitsToFallPhaseThree: Math.ceil(playerHealth / hardest(2)),
    shortestTelegraphMs: Math.min(...specs.flatMap((spec) => [...spec.windupMs])),
    enemyHitsToFall: Math.ceil(playerHealth / enemyHardest),
  };
}

export function balanceTable() {
  return NIGHTS.map((night) => balanceRow(night));
}
