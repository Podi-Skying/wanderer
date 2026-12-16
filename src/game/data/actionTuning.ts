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
