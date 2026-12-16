import { describe, expect, it } from 'vitest';
import { COMBAT_FEEL } from '../data/actionTuning';
import {
  awakenBoss, createStoneGateBoss, damageBoss, exposeBossShell, phaseForHealth, slamHits, stepBoss, STONE_GATE,
  type BossState,
} from './stoneGateBoss';

function runUntil(state: BossState, from: number, to: number, step = 16) {
  const events = [];
  let current = state;
  for (let t = from; t <= to; t += step) {
    const result = stepBoss(current, t);
    current = result.state;
    events.push(...result.events.map((event) => ({ ...event, t })));
  }
  return { state: current, events };
}

describe('stone gate sentinel boss', () => {
  it('has 450 health and splits into phases at 60% and 30%', () => {
    expect(createStoneGateBoss().health).toBe(450);
    expect(phaseForHealth(450)).toBe(1);
    expect(phaseForHealth(271)).toBe(1);
    expect(phaseForHealth(270)).toBe(2);
    expect(phaseForHealth(136)).toBe(2);
    expect(phaseForHealth(135)).toBe(3);
  });

  it('cannot be hurt while dormant or waking up', () => {
    const boss = createStoneGateBoss();
    expect(damageBoss(boss, 50, 0).dealt).toBe(0);
    expect(damageBoss(awakenBoss(boss, 0), 50, 10).dealt).toBe(0);
  });

  it('wakes up, then telegraphs every attack for at least 350 ms before striking', () => {
    const { events } = runUntil(awakenBoss(createStoneGateBoss(), 0), 0, 12_000);
    expect(events[0].type).toBe('awakened');
    const telegraphs = events.filter((event) => event.type === 'telegraph');
    const strikes = events.filter((event) => event.type === 'strike');
    expect(telegraphs.length).toBeGreaterThan(2);
    telegraphs.forEach((telegraph, index) => {
      const strike = strikes[index];
      if (!strike) return;
      expect(strike.t - telegraph.t).toBeGreaterThanOrEqual(COMBAT_FEEL.minimumTelegraphMs);
    });
    expect(telegraphs.map((event) => (event as { attack: string }).attack).slice(0, 4))
      .toEqual(['slam', 'rockfall', 'slam', 'rockfall']);
  });

  it('stops at the 60% line, grows a night shell and only takes damage after the lantern breaks it', () => {
    let boss: BossState = { ...createStoneGateBoss(), mode: 'idle', modeEndsAt: 99_999 };
    const big = damageBoss(boss, 400, 0);
    expect(big.state.health).toBe(270);
    expect(big.events.map((event) => event.type)).toEqual(['phase', 'shellGrown']);
    boss = big.state;
    expect(damageBoss(boss, 20, 10).blockedByShell).toBe(true);
    let exposure = exposeBossShell(boss, true, 100, 0);
    for (let t = 100; t <= 2_000 && !exposure.broke; t += 100) exposure = exposeBossShell(exposure.state, true, 100, t);
    expect(exposure.broke).toBe(true);
    boss = exposure.state;
    expect(boss.mode).toBe('stagger');
    expect(exposeBossShell(boss, false, 16, 1_250).state).toBe(boss);
    const doubled = damageBoss(boss, 10, 1_300);
    expect(doubled.dealt).toBe(20);
  });

  it('regrows the shell in phase two after the stagger ends', () => {
    const boss: BossState = {
      ...createStoneGateBoss(), health: 200, phase: 2, mode: 'idle', modeEndsAt: 99_999,
      shellIntact: false, shellRegrowAt: 1_000,
    };
    const result = stepBoss(boss, 1_000);
    expect(result.state.shellIntact).toBe(true);
    expect(result.events).toContainEqual({ type: 'shellGrown' });
  });

  it('kneels for 1.5 s after each big move in phase three and drops more rocks', () => {
    const boss: BossState = { ...createStoneGateBoss(), health: 100, phase: 3, mode: 'idle', modeEndsAt: 0 };
    const { events } = runUntil(boss, 0, 9_000);
    const rock = events.find((event) => event.type === 'telegraph' && event.attack === 'rockfall');
    expect(rock).toMatchObject({ count: 5 });
    const kneel = events.find((event) => event.type === 'kneel');
    expect(kneel).toMatchObject({ durationMs: STONE_GATE.kneelMs });
  });

  it('is defeated at zero health', () => {
    const boss: BossState = { ...createStoneGateBoss(), health: 10, phase: 3, mode: 'idle', modeEndsAt: 99_999 };
    const result = damageBoss(boss, 30, 0);
    expect(result.state.mode).toBe('defeated');
    expect(result.events).toContainEqual({ type: 'defeated' });
  });

  it('slam only hits a grounded player inside its reach', () => {
    expect(slamHits(1_000, 1_200, true)).toBe(true);
    expect(slamHits(1_000, 1_200, false)).toBe(false);
    expect(slamHits(1_000, 1_500, true)).toBe(false);
  });
});
