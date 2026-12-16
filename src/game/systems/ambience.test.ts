import { describe, expect, it } from 'vitest';
import { NIGHTS } from '../data/nights';
import { ambienceFor, NIGHT_AMBIENCE } from './ambience';

describe('night ambience', () => {
  it('has one quiet soundscape for each night', () => {
    expect(NIGHT_AMBIENCE).toHaveLength(NIGHTS.length);
    NIGHT_AMBIENCE.forEach((def) => {
      expect(def.gain).toBeLessThanOrEqual(0.06);
      def.drones.forEach((hz) => expect(hz).toBeGreaterThan(40));
    });
  });

  it('falls back to the nearest night for out-of-range saves', () => {
    expect(ambienceFor(-3)).toBe(NIGHT_AMBIENCE[0]);
    expect(ambienceFor(99)).toBe(NIGHT_AMBIENCE[NIGHT_AMBIENCE.length - 1]);
  });
});
