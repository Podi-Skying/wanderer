import { describe, expect, it } from 'vitest';
import {
  createAdventureProfile,
  createAdventureRun,
  collectStarSand,
  clearAdventureCheckpoint,
  loadAdventureProfile,
  loadAdventureCheckpoint,
  saveAdventureProfile,
  saveAdventureCheckpoint,
  PROFILE_STORAGE_KEY,
  CHECKPOINT_STORAGE_KEY,
  unlockQSkill,
} from './adventure';

class MemoryStorage implements Storage {
  private values = new Map<string, string>();

  get length() { return this.values.size; }
  clear() { this.values.clear(); }
  getItem(key: string) { return this.values.get(key) ?? null; }
  key(index: number) { return [...this.values.keys()][index] ?? null; }
  removeItem(key: string) { this.values.delete(key); }
  setItem(key: string, value: string) { this.values.set(key, String(value)); }
}

describe('adventure profile and saves', () => {
  it('adds collected star sand to both the active run and saved profile as whole units', () => {
    const run = createAdventureRun('star-sand-run', 8);
    const profile = createAdventureProfile();
    const collected = collectStarSand(run, profile, 7.8);
    expect(collected.starSand).toBe(7);
    expect(collected.run.earnedStarSand).toBe(7);
    expect(collected.profile.starSand).toBe(7);
    expect(run.earnedStarSand).toBe(0);
    expect(profile.starSand).toBe(0);

    const invalid = collectStarSand(collected.run, collected.profile, Number.NaN);
    expect(invalid.run).toBe(collected.run);
    expect(invalid.profile).toBe(collected.profile);
    expect(invalid.starSand).toBe(0);
  });

  it('saves and loads the local-only profile while rejecting malformed data', () => {
    const storage = new MemoryStorage();
    const profile = { ...createAdventureProfile(), starSand: 35, completedRuns: 2 };
    expect(saveAdventureProfile(profile, storage)).toBe(true);
    expect(storage.getItem(PROFILE_STORAGE_KEY)).toContain('35');
    expect(loadAdventureProfile(storage)).toEqual(profile);

    storage.setItem(PROFILE_STORAGE_KEY, '{broken json');
    expect(loadAdventureProfile(storage)).toEqual(createAdventureProfile());
  });

  it('keeps the new Q skill locked in old profiles and unlocks it once the first-night boss falls', () => {
    const profile = createAdventureProfile();
    expect(profile.qSkillUnlocked).toBe(false);
    expect(unlockQSkill(profile).qSkillUnlocked).toBe(true);
    expect(unlockQSkill(unlockQSkill(profile))).toEqual(unlockQSkill(profile));

    const storage = new MemoryStorage();
    storage.setItem(PROFILE_STORAGE_KEY, JSON.stringify({
      version: 1, currency: 12, completedRuns: 0, bossWins: 0, claimedRewardIds: [],
    }));
    expect(loadAdventureProfile(storage).qSkillUnlocked).toBe(false);
    expect(loadAdventureProfile(storage).starSand).toBe(12);
  });

  it('saves and restores a lantern-stand checkpoint and clears it on request', () => {
    const storage = new MemoryStorage();
    const run = { ...createAdventureRun('checkpoint-run', 99), checkpoint: { x: 342, y: 620, lanternEnergy: 100 } };
    const profile = { ...createAdventureProfile(), starSand: 18 };
    expect(saveAdventureCheckpoint(run, profile, storage)).toBe(true);
    const checkpoint = loadAdventureCheckpoint(storage);
    expect(checkpoint?.run.checkpoint).toEqual(run.checkpoint);
    expect(checkpoint?.profile.starSand).toBe(18);
    expect(storage.getItem(CHECKPOINT_STORAGE_KEY)).not.toBeNull();
    expect(clearAdventureCheckpoint(storage)).toBe(true);
    expect(loadAdventureCheckpoint(storage)).toBeNull();
  });
});
