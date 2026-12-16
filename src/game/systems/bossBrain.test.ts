import { describe, expect, it } from 'vitest';
import { NIGHTS } from '../data/nights';
import {
  awakenNightBoss, chargeHits, createBoss, damageNightBoss, stepNightBoss, volleyTargets, type BossDefinition,
} from './bossBrain';

function playThrough(def: BossDefinition, ms: number) {
  let state = awakenNightBoss(def, createBoss(def), 0);
  const attacks: string[] = [];
  for (let t = 0; t <= ms; t += 16) {
    const result = stepNightBoss(def, state, t);
    state = result.state;
    result.events.forEach((event) => { if (event.type === 'strike') attacks.push(event.attack); });
  }
  return attacks;
}

describe('shared boss brain', () => {
  it('runs every boss of the seven nights through its first pattern', () => {
    NIGHTS.forEach((night) => {
      const def = night.boss.def;
      const attacks = playThrough(def, 15_000);
      expect(attacks.slice(0, def.patterns[0].length), def.id).toEqual([...def.patterns[0]]);
    });
  });

  it('grows a night shell at 60% for bosses that have one', () => {
    NIGHTS.forEach((night) => {
      const def = night.boss.def;
      const boss = { ...createBoss(def), mode: 'idle' as const, modeEndsAt: 99_999 };
      const hit = damageNightBoss(def, boss, def.maxHealth, 0);
      expect(hit.state.health).toBe(Math.round(def.maxHealth * def.phaseTwoAt));
      expect(hit.state.shellIntact).toBe(def.shellInPhaseTwo);
    });
  });

  it('hits a charge only on the ground along its path', () => {
    expect(chargeHits(1_000, 600, 800, 0)).toBe(true);
    expect(chargeHits(1_000, 600, 800, 120)).toBe(false);
    expect(chargeHits(1_000, 600, 300, 0)).toBe(false);
  });

  it('aims the first volley shot at the player and keeps the rest inside the arena', () => {
    const targets = volleyTargets(5, 5_400, 5_000, 6_200);
    expect(targets[0]).toBe(5_400);
    expect(targets).toHaveLength(5);
    targets.forEach((x) => {
      expect(x).toBeGreaterThanOrEqual(5_060);
      expect(x).toBeLessThanOrEqual(6_140);
    });
  });
});
