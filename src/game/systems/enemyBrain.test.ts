import { describe, expect, it } from 'vitest';
import { COMBAT_FEEL } from '../data/actionTuning';
import {
  createEnemyBrain, damageEnemyBrain, exposeShell, stepEnemy, stepMoth, telegraphMs, type EnemyArchetype,
} from './enemyBrain';

const doll: EnemyArchetype = {
  id: 'doll', name: '霧林草偶', maxHealth: 40, patrolSpeed: 40, chaseSpeed: 90,
  aggroRange: 380, attackRange: 120, hitReach: 130, windupMs: 200, recoverMs: 600,
  attackDamage: 12, contactDamage: 8, lungePx: 0, shelled: false, hitStaggerMs: 220,
  lampShards: 2, starSand: 2,
};

const base = { deltaMs: 16, x: 500, enemyY: 600, playerY: 600, homeLeft: 300, homeRight: 700 };

describe('field enemy brain', () => {
  it('never telegraphs for less than 350 ms', () => {
    expect(telegraphMs(doll)).toBe(COMBAT_FEEL.minimumTelegraphMs);
    expect(telegraphMs({ ...doll, windupMs: 900 })).toBe(900);
  });

  it('patrols, then chases the player, then winds up and strikes', () => {
    let brain = createEnemyBrain(doll);
    let step = stepEnemy(brain, doll, { ...base, now: 0, playerX: 1_200 });
    expect(step.brain.mode).toBe('patrol');
    step = stepEnemy(step.brain, doll, { ...base, now: 16, playerX: 800 });
    expect(step.brain.mode).toBe('chase');
    expect(step.velocityX).toBe(doll.chaseSpeed);
    step = stepEnemy(step.brain, doll, { ...base, now: 32, playerX: 600 });
    expect(step.brain.mode).toBe('windup');
    expect(step.events[0]).toMatchObject({ type: 'telegraph', direction: 1, durationMs: 350 });
    brain = step.brain;
    step = stepEnemy(brain, doll, { ...base, now: 32 + 349, playerX: 600 });
    expect(step.events).toEqual([]);
    step = stepEnemy(brain, doll, { ...base, now: 32 + 350, playerX: 600 });
    expect(step.events[0]).toMatchObject({ type: 'strike', damage: 12 });
    expect(step.brain.mode).toBe('recover');
  });

  it('ignores a player on a different floor', () => {
    const step = stepEnemy(createEnemyBrain(doll), doll, { ...base, now: 0, playerX: 560, playerY: 300 });
    expect(step.brain.mode).toBe('patrol');
  });

  it('does not chase past the edge of its home area', () => {
    const step = stepEnemy(createEnemyBrain(doll), doll, { ...base, x: 700, now: 0, playerX: 900 });
    expect(step.velocityX).toBe(0);
  });

  it('staggers on hit but keeps a committed windup', () => {
    const hit = damageEnemyBrain(createEnemyBrain(doll), doll, 10, 0);
    expect(hit.brain.mode).toBe('stagger');
    expect(hit.brain.health).toBe(30);
    const winding = { ...createEnemyBrain(doll), mode: 'windup' as const, modeEndsAt: 500 };
    expect(damageEnemyBrain(winding, doll, 10, 0).brain.mode).toBe('windup');
  });

  it('blocks damage until the night shell breaks, then takes double damage while staggered', () => {
    const shelled = { ...doll, shelled: true };
    let brain = createEnemyBrain(shelled);
    expect(damageEnemyBrain(brain, shelled, 10, 0)).toMatchObject({ dealt: 0, blockedByShell: true });
    let exposure = exposeShell(brain, true, 100, 0, 1_200);
    expect(exposure.progress).toBeCloseTo(100 / 1_200);
    exposure = exposeShell(exposure.brain, false, 100, 100, 1_200);
    expect(exposure.brain.shellExposureMs).toBe(0);
    brain = exposure.brain;
    for (let t = 0; t < 1_300; t += 100) brain = exposeShell(brain, true, 100, t, 1_200).brain;
    expect(brain.shellIntact).toBe(false);
    expect(brain.mode).toBe('stagger');
    const doubled = damageEnemyBrain(brain, shelled, 10, 1_300);
    expect(doubled.dealt).toBe(20);
    const later = damageEnemyBrain(brain, shelled, 10, 1_200 + COMBAT_FEEL.shellBreakStaggerMs + 10);
    expect(later.dealt).toBe(10);
  });

  it('dies at zero health and stops acting', () => {
    const result = damageEnemyBrain(createEnemyBrain(doll), doll, 99, 0);
    expect(result.killed).toBe(true);
    expect(stepEnemy(result.brain, doll, { ...base, now: 10, playerX: 520 }).events).toEqual([]);
  });

  it('lantern moths fly toward a raised lantern and return home otherwise', () => {
    const moth = { x: 0, y: 0, homeX: 0, homeY: 0, health: 1 };
    const drawn = stepMoth(moth, { x: 300, y: 0, raised: true }, 50, 0);
    expect(drawn.x).toBeGreaterThan(5);
    const idle = stepMoth(moth, { x: 300, y: 0, raised: false }, 50, 0);
    expect(Math.abs(idle.x)).toBeLessThan(10);
  });
});
