export const ACTION_RULES = {
  maxPlayerHealth: 100,
  maxLanternEnergy: 100,
  meleeDamage: 18,
  spellDamage: 24,
  spellCost: 30,
  lanternRegenPerSecond: 8,
  lanternEnergyOnHit: 6,
  fallDamage: 18,
  enemyContactDamage: 12,
  invulnerabilityMs: 800,
  walkSpeed: 255,
  jumpVelocity: -560,
  doubleJumpVelocity: -500,
  jumpCutMultiplier: 0.48,
  coyoteTimeMs: 100,
  jumpBufferMs: 120,
  dashDurationMs: 320,
  dashInvulnerabilityMs: 220,
  dashCooldownMs: 1_100,
  dashSpeed: 590,
  enemyKnockbackSpeed: 240,
  playerKnockbackSpeed: 260,
  playerKnockbackDurationMs: 180,
  enemyKnockbackDeceleration: 820,
  meleeCooldownMs: 650,
  spellCooldownMs: 3_200,
  starfireDamage: 12,
  starfireCost: 6,
  starfireCooldownMs: 600,
  jumpActionPoseMs: 120,
  meleeActionPoseMs: 250,
  hitStopMs: 60,
  comboThirdHitStopMs: 90,
  lanternHoldDrainPerSecond: 20,
  lanternMinimumRadius: 90,
  lanternMaximumRadius: 260,
  lanternFullRadius: 260,
  lanternEmptyRadius: 90,
  lanternRaisedRadiusMultiplier: 2,
  shellBreakLightMs: 1_200,
} as const;

export function canJumpFromGroundGrace(isGrounded: boolean, lastGroundedAt: number, now: number) {
  return isGrounded || now - lastGroundedAt <= ACTION_RULES.coyoteTimeMs;
}

export function hasBufferedJump(bufferedAt: number, now: number) {
  return now - bufferedAt <= ACTION_RULES.jumpBufferMs;
}

export function cutJumpVelocity(velocityY: number) {
  return velocityY < 0 ? velocityY * ACTION_RULES.jumpCutMultiplier : velocityY;
}

/**
 * 第 1 夜垂直切片的手感數值（設計文件第 5 節）。
 * 新的數值放在這裡，不改上面 ACTION_RULES，讓第 2 夜之後的舊場景維持原狀。
 */
export const COMBAT_FEEL = {
  /** 提燈斬三段：傷害 10 / 10 / 16 */
  comboDamage: [10, 10, 16] as readonly number[],
  comboWindupMs: 70,
  comboActiveMs: 90,
  comboRecoveryMs: 180,
  /** 收招最後這段時間內再按，可以接下一段 */
  comboChainWindowMs: 100,
  /** 小怪被打退的距離（px），第三段加倍 */
  enemyKnockbackPx: 24,
  enemyKnockbackFinisherPx: 48,
  playerRecoilPx: 6,
  hitStopMs: 60,
  finisherHitStopMs: 90,
  /** 閃避：320 毫秒、150 px、前 220 毫秒無敵、冷卻 350 毫秒、空中一次 */
  dashDurationMs: 320,
  dashDistancePx: 150,
  dashInvulnerableMs: 220,
  dashCooldownMs: 350,
  /** 主角受傷 */
  hurtHitStopMs: 80,
  hurtKnockbackPx: 60,
  hurtInvulnerableMs: 800,
  /** 敵人每招出手前至少要有的預備時間 */
  minimumTelegraphMs: 350,
  /** 星火：每次 20 燈火 */
  starfireCost: 20,
  starfireDamage: 14,
  starfireSpeed: 760,
  starfireCooldownMs: 450,
  /** 篇章技能（Q 石門之息）：每次 35 燈火 */
  chapterSkillCost: 35,
  chapterSkillDamage: 30,
  /** 夜殼碎裂後：僵直 3 秒、受到兩倍傷害 */
  shellBreakStaggerMs: 3_000,
  shellBreakDamageMultiplier: 2,
  /** 沙文平台：放開舉燈後 2 秒消失 */
  veiledPlatformLingerMs: 2_000,
  /** 燈屑補 10 燈火 */
  lampShardEnergy: 10,
} as const;
