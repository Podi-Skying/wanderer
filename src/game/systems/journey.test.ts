import { describe, expect, it } from 'vitest';
import { createAdventureProfile, createAdventureRun } from './adventure';
import { abilitiesOf, completeNight, grantAbility, hasAbility, NIGHT_COUNT, nightIndexOf } from './journey';

describe('seven-night journey', () => {
  it('reads the night from the save, and maps old saves to the right night', () => {
    const run = createAdventureRun('r', 1);
    expect(nightIndexOf(run)).toBe(0);
    expect(nightIndexOf({ ...run, stageIndex: 1 })).toBe(0);
    expect(nightIndexOf({ ...run, stageIndex: 3 })).toBe(1);
    expect(nightIndexOf({ ...run, nightIndex: 4 })).toBe(4);
    expect(nightIndexOf({ ...run, nightIndex: 99 })).toBe(NIGHT_COUNT - 1);
  });

  it('grants each ability once and ignores unknown ids from old saves', () => {
    let run = grantAbility(createAdventureRun('r', 1), 'mistStep');
    run = grantAbility(run, 'mistStep');
    expect(abilitiesOf(run)).toEqual(['mistStep']);
    expect(abilitiesOf({ ...run, abilities: ['mistStep', 'flying'] })).toEqual(['mistStep']);
    expect(hasAbility(run, 'sandWalk')).toBe(false);
  });

  it('pays star sand once per night, gives the ability and moves on to the next night', () => {
    const run = createAdventureRun('r', 1);
    const profile = createAdventureProfile();
    const first = completeNight(run, profile, 0, 80, 'mistStep', 'stone-gate-breath');
    expect(first.reward).toBe(30);
    expect(first.run.nightIndex).toBe(1);
    expect(first.run.checkpoint).toBeUndefined();
    expect(hasAbility(first.run, 'mistStep')).toBe(true);
    expect(first.profile.unlockedChapters).toContain('stone-gate-breath');
    expect(first.profile.bossWins).toBe(1);
    // 同一夜再交一次不會重複給
    expect(completeNight(first.run, first.profile, 0, 80, 'mistStep', null).reward).toBe(0);
  });

  it('ends the journey after the seventh night', () => {
    let run = createAdventureRun('r', 1);
    let profile = createAdventureProfile();
    for (let night = 0; night < NIGHT_COUNT; night += 1) {
      const result = completeNight(run, profile, night, 30, null, null);
      run = result.run;
      profile = result.profile;
      expect(result.journeyComplete).toBe(night === NIGHT_COUNT - 1);
    }
    expect(run.status).toBe('victory');
    expect(run.playerHealth).toBe(60);
    expect(profile.completedRuns).toBe(1);
    expect(profile.bossWins).toBe(7);
  });
});
