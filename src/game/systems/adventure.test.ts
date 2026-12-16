import { describe, expect, it } from 'vitest';
import {
  addRewardCard,
  advanceAdventure,
  createAdventureProfile,
  createAdventureRun,
  collectStarSand,
  clearAdventureCheckpoint,
  healAdventureRun,
  loadAdventureProfile,
  loadAdventureCheckpoint,
  recordAdventureDefeat,
  recordEncounterVictory,
  saveAdventureProfile,
  saveAdventureCheckpoint,
  upgradeDeckCard,
  PROFILE_STORAGE_KEY,
  CHECKPOINT_STORAGE_KEY,
  ADVENTURE_CARD_REWARDS,
  unlockQSkill,
  unlockStoryChapter,
  STONE_GATE_CHAPTER_ID,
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

describe('adventure progression across five nights', () => {
  it('awards each encounter star sand once and completes the final run', () => {
    let run = createAdventureRun('test-run', 123);
    let profile = createAdventureProfile();
    const rewards = [10, 20, 10, 15, 15, 25];

    rewards.forEach((reward, stageIndex) => {
      const receipt = recordEncounterVictory(run, profile, 70 - stageIndex * 5);
      expect(receipt.reward).toBe(reward);
      run = receipt.run;
      profile = receipt.profile;
      expect(run.playerHealth).toBe(70 - stageIndex * 5);
      const duplicate = recordEncounterVictory(run, profile, run.playerHealth);
      expect(duplicate.reward).toBe(0);
      expect(duplicate.profile.starSand).toBe(profile.starSand);
      if (stageIndex < rewards.length - 1) run = advanceAdventure(run);
    });

    expect(profile.starSand).toBe(95);
    expect(profile.claimedRewardIds).toHaveLength(6);
    expect(profile.completedRuns).toBe(1);
    expect(profile.bossWins).toBe(2);
    expect(run.status).toBe('victory');
  });

  it('keeps already earned star sand when a later encounter ends the run', () => {
    let run = createAdventureRun('loss-run', 42);
    const first = recordEncounterVictory(run, createAdventureProfile(), 65);
    run = advanceAdventure(first.run);
    const defeated = recordAdventureDefeat(run);
    expect(defeated.status).toBe('defeat');
    expect(defeated.playerHealth).toBe(0);
    expect(first.profile.starSand).toBe(10);
    expect(first.profile.claimedRewardIds).toHaveLength(1);
  });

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

  it('adds a reward card, strengthens a chosen card, and caps healing', () => {
    const run = createAdventureRun('growth-run', 11);
    const expanded = addRewardCard(run, ADVENTURE_CARD_REWARDS[0]);
    expect(expanded.deck).toHaveLength(run.deck.length + 1);
    expect(expanded.deck.at(-1)?.id).toContain('reward-mooncut');
    expect(addRewardCard(expanded, ADVENTURE_CARD_REWARDS[0])).toBe(expanded);

    const starter = run.deck[0];
    const upgraded = upgradeDeckCard(run, starter.id);
    expect(upgraded.deck[0].effects[0]).toEqual({ type: 'damage', amount: 16 });
    expect(upgraded.deck[0].name).toContain('強化1');
    expect(upgradeDeckCard(upgraded, starter.id).deck[0].effects[0]).toEqual({ type: 'damage', amount: 20 });

    const hurt = { ...run, playerHealth: 92 };
    expect(healAdventureRun(hurt, 20).playerHealth).toBe(100);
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
    expect(unlockStoryChapter(profile, STONE_GATE_CHAPTER_ID).unlockedChapters).toEqual([STONE_GATE_CHAPTER_ID]);
    expect(unlockStoryChapter(unlockStoryChapter(profile, STONE_GATE_CHAPTER_ID), STONE_GATE_CHAPTER_ID).unlockedChapters).toHaveLength(1);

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
