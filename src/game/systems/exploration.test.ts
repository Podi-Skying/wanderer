import { describe, expect, it } from 'vitest';
import {
  EXPLORER_SPEED,
  explorerScaleAt,
  facingFromInput,
  FOREST_GATE,
  isNearForestGate,
  moveExplorer,
} from './exploration';

describe('keyboard forest exploration', () => {
  it('maps arrow directions to the correct character view', () => {
    expect(facingFromInput({ x: 0, y: -1 })).toBe('back');
    expect(facingFromInput({ x: 0, y: 1 })).toBe('front');
    expect(facingFromInput({ x: -1, y: 0 })).toBe('left');
    expect(facingFromInput({ x: 1, y: 0 })).toBe('right');
    expect(facingFromInput({ x: 0, y: 0 })).toBeNull();
  });

  it('normalizes diagonal movement and caps a frame delta', () => {
    const start = { x: 640, y: 580 };
    const diagonal = moveExplorer(start, { x: 1, y: -1 }, 1_000);
    const cardinal = moveExplorer(start, { x: 1, y: 0 }, 50);
    expect(diagonal.x - start.x).toBeCloseTo(EXPLORER_SPEED * 0.05 / Math.sqrt(2));
    expect(start.y - diagonal.y).toBeCloseTo(EXPLORER_SPEED * 0.05 / Math.sqrt(2));
    expect(cardinal.x - start.x).toBeCloseTo(EXPLORER_SPEED * 0.05);
  });

  it('keeps the traveler within the path and changes scale with perspective', () => {
    const start = { x: 640, y: 580 };
    let moved = start;
    for (let frame = 0; frame < 200; frame += 1) moved = moveExplorer(moved, { x: 0, y: -1 }, 50);
    expect(moved.y).toBe(298);
    expect(moved.x).toBeGreaterThanOrEqual(FOREST_GATE.x - 100);
    expect(moved.x).toBeLessThanOrEqual(FOREST_GATE.x + 100);
    expect(explorerScaleAt(298)).toBeLessThan(explorerScaleAt(652));
  });

  it('allows interaction only when close to the moon gate', () => {
    expect(isNearForestGate(FOREST_GATE)).toBe(true);
    expect(isNearForestGate({ x: 640, y: 580 })).toBe(false);
  });
});
