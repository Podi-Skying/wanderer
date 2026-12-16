import { describe, expect, it } from 'vitest';
import { lanternLightRadius } from './actionCombat';
import { ACTION_RULES } from '../data/actionTuning';
import { canJumpFromGroundGrace, cutJumpVelocity, hasBufferedJump } from '../data/actionTuning';

describe('action tuning and lantern light', () => {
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

  it('scales the lantern light by stored energy', () => {
    expect(lanternLightRadius(100)).toBe(260);
    expect(lanternLightRadius(0)).toBe(90);
    expect(lanternLightRadius(100, true)).toBe(520);
  });
});
