import { describe, expect, it } from 'vitest';
import {
  ACTION_RULES,
  createActionCombatState,
  damageEnemy,
  damagePlayer,
  regenerateLantern,
  trySpendLantern,
} from './actionCombat';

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
});
