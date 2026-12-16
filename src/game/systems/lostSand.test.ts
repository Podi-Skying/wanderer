import { describe, expect, it } from 'vitest';
import { collectStarSand, createAdventureProfile, createAdventureRun } from './adventure';
import { carriedSandOf, carrySand, dropSandOnDeath, lostSandHere, recoverLostSand, settleSand } from './lostSand';

function pickUp(amount: number, run = createAdventureRun('r', 1), profile = { ...createAdventureProfile(), starSand: 40 }) {
  const result = collectStarSand(run, profile, amount);
  return { run: carrySand(result.run, result.starSand), profile: result.profile };
}

describe('lost star sand', () => {
  it('keeps star sand picked up since the last lamp as not yet settled', () => {
    const { run, profile } = pickUp(12);
    expect(carriedSandOf(run)).toBe(12);
    expect(profile.starSand).toBe(52);
    expect(carriedSandOf(settleSand(run))).toBe(0);
  });

  it('leaves the unsettled sand where the cat fell, and settled sand stays safe', () => {
    const { run, profile } = pickUp(12);
    const drop = dropSandOnDeath(run, profile, 2, 1_234.6);
    expect(drop.dropped).toBe(12);
    expect(drop.profile.starSand).toBe(40);
    expect(drop.run.lostSand).toEqual({ nightIndex: 2, x: 1_235, amount: 12 });
    expect(lostSandHere(drop.run, 2)).not.toBeNull();
    expect(lostSandHere(drop.run, 3)).toBeNull();
  });

  it('gives the sand back on touch, still unsettled until the next lamp', () => {
    const { run, profile } = pickUp(12);
    const drop = dropSandOnDeath(run, profile, 0, 900);
    const back = recoverLostSand(drop.run, drop.profile);
    expect(back.recovered).toBe(12);
    expect(back.profile.starSand).toBe(52);
    expect(back.run.lostSand).toBeUndefined();
    expect(carriedSandOf(back.run)).toBe(12);
  });

  it('scatters the old pile when the cat falls again before getting it back', () => {
    const first = pickUp(12);
    const fell = dropSandOnDeath(first.run, first.profile, 0, 900);
    const again = pickUp(5, fell.run, fell.profile);
    const second = dropSandOnDeath(again.run, again.profile, 0, 1_500);
    expect(second.scattered).toBe(12);
    expect(second.run.lostSand).toEqual({ nightIndex: 0, x: 1_500, amount: 5 });
    expect(second.profile.starSand).toBe(40);
  });

  it('drops nothing when nothing was carried', () => {
    const run = createAdventureRun('r', 1);
    const drop = dropSandOnDeath(run, createAdventureProfile(), 0, 500);
    expect(drop.dropped).toBe(0);
    expect(drop.run.lostSand).toBeUndefined();
  });
});
