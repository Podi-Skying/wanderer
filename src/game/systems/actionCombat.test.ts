import { describe, expect, it } from 'vitest';
import {
  ACTION_RULES,
  createActionCombatState,
  damageEnemy,
  damagePlayer,
  drainLantern,
  lanternLightRadius,
  refillLantern,
  restoreLanternEnergy,
  regenerateLantern,
  trySpendLantern,
} from './actionCombat';
import { canJumpFromGroundGrace, cutJumpVelocity, hasBufferedJump } from '../data/actionTuning';

describe('real-time action combat state', () => {
  it('clamps melee and spell damage at zero enemy health', () => {
    const state = createActionCombatState(100, 20);

    expect(damageEnemy(state, ACTION_RULES.meleeDamage).enemyHealth).toBe(2);
    expect(damageEnemy(state, ACTION_RULES.spellDamage).enemyHealth).toBe(0);
    expect(damageEnemy(state, 24).enemyHealth).toBe(0);
  });

  it('clamps incoming damage at zero player health', () => {
    const state = createActionCombatState(10, 60);

    expect(damagePlayer(state, 12).playerHealth).toBe(0);
  });

  it('spends lantern energy only when the spell is affordable', () => {
    const state = { ...createActionCombatState(100, 60), lanternEnergy: 25 };
    const failed = trySpendLantern(state, ACTION_RULES.spellCost);
    const cast = trySpendLantern(state, 20);

    expect(failed.spent).toBe(false);
    expect(failed.state).toBe(state);
    expect(cast.spent).toBe(true);
    expect(cast.state.lanternEnergy).toBe(5);
  });

  it('regenerates lantern energy without exceeding its maximum', () => {
    const state = { ...createActionCombatState(100, 60), lanternEnergy: 99.8 };

    expect(regenerateLantern(state, 100).lanternEnergy).toBe(100);
  });

  it('allows coyote jumps and buffered jumps only inside their timing windows', () => {
    expect(canJumpFromGroundGrace(false, 1_000, 1_100)).toBe(true);
    expect(canJumpFromGroundGrace(false, 1_000, 1_101)).toBe(false);
    expect(hasBufferedJump(1_000, 1_120)).toBe(true);
    expect(hasBufferedJump(1_000, 1_121)).toBe(false);
  });

  it('cuts upward jump velocity when the jump button is released', () => {
    expect(cutJumpVelocity(-560)).toBeCloseTo(-268.8);
    expect(cutJumpVelocity(120)).toBe(120);
  });

  it('keeps the agreed combat feel values in one tuning profile', () => {
    expect(ACTION_RULES.invulnerabilityMs).toBe(800);
    expect(ACTION_RULES.dashDurationMs).toBe(320);
    expect(ACTION_RULES.dashInvulnerabilityMs).toBe(220);
    expect(ACTION_RULES.coyoteTimeMs).toBe(100);
    expect(ACTION_RULES.jumpBufferMs).toBe(120);
    expect(ACTION_RULES.hitStopMs).toBe(60);
    expect(ACTION_RULES.comboThirdHitStopMs).toBe(90);
  });

  it('drains and refills lantern energy and scales its light by stored energy', () => {
    const state = { ...createActionCombatState(100, 60), lanternEnergy: 50 };
    expect(drainLantern(state, 100).lanternEnergy).toBe(48);
    expect(drainLantern({ ...state, lanternEnergy: 1 }, 100).lanternEnergy).toBe(0);
    expect(refillLantern(state).lanternEnergy).toBe(100);
    expect(restoreLanternEnergy(state, ACTION_RULES.lanternEnergyOnHit).lanternEnergy).toBe(56);
    expect(restoreLanternEnergy({ ...state, lanternEnergy: 99 }, 6).lanternEnergy).toBe(100);
    expect(lanternLightRadius(100)).toBe(260);
    expect(lanternLightRadius(0)).toBe(90);
    expect(lanternLightRadius(100, true)).toBe(520);
  });
});
