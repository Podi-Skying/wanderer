import { describe, expect, it } from 'vitest';
import {
  canAirDash, inkLineLaunch, maxGapPx, maxJumps, maxRisePx, nearestInkHook, puppetBreaksWall, quicksandAt, quicksandEffect,
} from './traversal';

describe('traversal abilities', () => {
  it('measures how far and how high the cat can get with each kit', () => {
    const base = { airDash: false, doubleJump: false };
    expect(maxRisePx(base)).toBe(142);
    expect(maxRisePx({ ...base, doubleJump: true })).toBe(256);
    expect(maxGapPx(base)).toBe(259);
    expect(maxGapPx({ airDash: true, doubleJump: false })).toBe(409);
    expect(maxGapPx({ airDash: true, doubleJump: true })).toBe(569);
  });

  it('only allows an air dash after 霧行, and one jump until 紙鳶', () => {
    expect(canAirDash(true, true, false)).toBe(true);
    expect(canAirDash(false, false, false)).toBe(false);
    expect(canAirDash(false, false, true)).toBe(true);
    expect(canAirDash(false, true, true)).toBe(false);
    expect(maxJumps(false)).toBe(1);
    expect(maxJumps(true)).toBe(2);
  });

  it('slows the cat in quicksand and swallows it in deep sand until 沙行', () => {
    const zones = [{ from: 100, to: 300, deep: false }, { from: 500, to: 700, deep: true }];
    expect(quicksandAt(zones, 50)).toBeNull();
    expect(quicksandEffect(quicksandAt(zones, 200), false).speedMultiplier).toBeLessThan(1);
    expect(quicksandEffect(quicksandAt(zones, 200), false).sinkPxPerSecond).toBe(0);
    expect(quicksandEffect(quicksandAt(zones, 600), false).sinkPxPerSecond).toBeGreaterThan(0);
    expect(quicksandEffect(quicksandAt(zones, 600), true)).toEqual({ speedMultiplier: 1, jumpMultiplier: 1, sinkPxPerSecond: 0 });
  });

  it('breaks a cracked wall only when dashing into it with 影偶', () => {
    expect(puppetBreaksWall(true, true, 980, 1_000, 1)).toBe(true);
    expect(puppetBreaksWall(false, true, 980, 1_000, 1)).toBe(false);
    expect(puppetBreaksWall(true, false, 980, 1_000, 1)).toBe(false);
    expect(puppetBreaksWall(true, true, 900, 1_000, 1)).toBe(false);
    expect(puppetBreaksWall(true, true, 1_020, 1_000, -1)).toBe(true);
  });

  it('pulls toward the nearest hook in range with 墨線 and flings the cat upward', () => {
    const hooks = [{ x: 400, y: 300 }, { x: 900, y: 300 }];
    expect(nearestInkHook(hooks, 300, 400, false)).toBeNull();
    expect(nearestInkHook(hooks, 300, 400, true)).toEqual({ x: 400, y: 300 });
    expect(nearestInkHook(hooks, 650, 560, true)).toBeNull();
    const launch = inkLineLaunch(300, 400, { x: 600, y: 300 });
    expect(launch.vx).toBeGreaterThan(0);
    expect(launch.vy).toBeLessThanOrEqual(-380);
  });
});
