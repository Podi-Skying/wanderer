import { describe, expect, it } from 'vitest';
import {
  ENEMY_SPAWNS, GROUND_SEGMENTS, LAMP_STANDS, NIGHT_ONE, thornsOut, THORN_CYCLE, VEILED_PLATFORMS, veiledPlatformSolid,
} from './nightOneLevel';

describe('night one level data', () => {
  it('veiled platforms stay solid for 2 s after the lantern is lowered', () => {
    expect(veiledPlatformSolid(true, 0, 10_000)).toBe(true);
    expect(veiledPlatformSolid(false, 1_000, 2_900)).toBe(true);
    expect(veiledPlatformSolid(false, 1_000, 3_100)).toBe(false);
  });

  it('thorns cycle out then in', () => {
    expect(thornsOut(0)).toBe(true);
    expect(thornsOut(THORN_CYCLE.outMs + 10)).toBe(false);
    expect(thornsOut(THORN_CYCLE.outMs + THORN_CYCLE.inMs + 10)).toBe(true);
  });

  it('the broken path cannot be crossed without the veiled platforms', () => {
    const gap = GROUND_SEGMENTS[2].from - GROUND_SEGMENTS[1].to;
    // 跳躍＋二段跳＋空中閃避最多約 550 px，斷路要比這更寬
    expect(gap).toBeGreaterThan(560);
    VEILED_PLATFORMS.forEach((platform) => {
      expect(platform.x).toBeGreaterThan(GROUND_SEGMENTS[1].to);
      expect(platform.x).toBeLessThan(GROUND_SEGMENTS[2].from);
    });
  });

  it('places lamp stands before the boss arena and enemies on solid ground', () => {
    LAMP_STANDS.forEach((stand) => expect(stand.x).toBeLessThan(NIGHT_ONE.arenaLeft));
    ENEMY_SPAWNS.forEach((spawn) => {
      const onGround = GROUND_SEGMENTS.some((segment) => spawn.homeLeft >= segment.from && spawn.homeRight <= segment.to);
      expect(onGround).toBe(true);
    });
  });
});
