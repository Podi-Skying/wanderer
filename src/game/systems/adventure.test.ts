import { describe, expect, it } from 'vitest';
import {
  addRewardCard,
  advanceAdventure,
  createAdventureProfile,
  createAdventureRun,
  collectAdventureCoins,
  healAdventureRun,
  loadAdventureProfile,
  recordAdventureDefeat,
  recordEncounterVictory,
  saveAdventureProfile,
  upgradeDeckCard,
  PROFILE_STORAGE_KEY,
  ADVENTURE_CARD_REWARDS,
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

describe('five-stage adventure progression', () => {
  it('awards each encounter currency once and completes the final run', () => {
    let run = createAdventureRun('test-run', 123);
    let profile = createAdventureProfile();
    const rewards = [10, 10, 15, 15, 25];

    rewards.forEach((reward, stageIndex) => {
      const receipt = recordEncounterVictory(run, profile, 70 - stageIndex * 5);
      expect(receipt.reward).toBe(reward);
      run = receipt.run;
      profile = receipt.profile;
      expect(run.playerHealth).toBe(70 - stageIndex * 5);
      const duplicate = recordEncounterVictory(run, profile, run.playerHealth);
      expect(duplicate.reward).toBe(0);
      expect(duplicate.profile.currency).toBe(profile.currency);
      if (stageIndex < rewards.length - 1) run = advanceAdventure(run);
    });

    expect(profile.currency).toBe(75);
    expect(profile.claimedRewardIds).toHaveLength(5);
    expect(profile.completedRuns).toBe(1);
    expect(profile.bossWins).toBe(1);
    expect(run.status).toBe('victory');
  });

  it('keeps already earned profile currency when a later encounter ends the run', () => {
    let run = createAdventureRun('loss-run', 42);
    const first = recordEncounterVictory(run, createAdventureProfile(), 65);
    run = advanceAdventure(first.run);
    const defeated = recordAdventureDefeat(run);
    expect(defeated.status).toBe('defeat');
    expect(defeated.playerHealth).toBe(0);
    expect(first.profile.currency).toBe(10);
    expect(first.profile.claimedRewardIds).toHaveLength(1);
  });

  it('adds collected coins to both the active run and saved profile exactly as whole coins', () => {
    const run = createAdventureRun('coin-run', 8);
    const profile = createAdventureProfile();
    const collected = collectAdventureCoins(run, profile, 7.8);
    expect(collected.coins).toBe(7);
    expect(collected.run.earnedCurrency).toBe(7);
    expect(collected.profile.currency).toBe(7);
    expect(run.earnedCurrency).toBe(0);
    expect(profile.currency).toBe(0);

    const invalid = collectAdventureCoins(collected.run, collected.profile, Number.NaN);
    expect(invalid.run).toBe(collected.run);
    expect(invalid.profile).toBe(collected.profile);
    expect(invalid.coins).toBe(0);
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
    const profile = { ...createAdventureProfile(), currency: 35, completedRuns: 2 };
    expect(saveAdventureProfile(profile, storage)).toBe(true);
    expect(storage.getItem(PROFILE_STORAGE_KEY)).toContain('35');
    expect(loadAdventureProfile(storage)).toEqual(profile);

    storage.setItem(PROFILE_STORAGE_KEY, '{broken json');
    expect(loadAdventureProfile(storage)).toEqual(createAdventureProfile());
  });
});
