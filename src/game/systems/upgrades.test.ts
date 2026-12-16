import { describe, expect, it } from 'vitest';
import { createAdventureProfile, loadAdventureProfile, saveAdventureProfile } from './adventure';
import {
  buyUpgrade, chapterDamageFor, maxHealthFor, maxLanternEnergyFor, nextUpgradeCost, UPGRADES, upgradeLevel,
} from './upgrades';
import { NIGHT_STAR_SAND_REWARDS } from './journey';

function memoryStorage(): Storage {
  const map = new Map<string, string>();
  return {
    get length() { return map.size; },
    clear: () => map.clear(),
    getItem: (key) => map.get(key) ?? null,
    key: (index) => [...map.keys()][index] ?? null,
    removeItem: (key) => { map.delete(key); },
    setItem: (key, value) => { map.set(key, value); },
  };
}

describe('lamp upgrades', () => {
  it('spends star sand and raises the level, and refuses when short', () => {
    const poor = { ...createAdventureProfile(), starSand: 30 };
    expect(buyUpgrade(poor, 'wick').bought).toBe(false);
    const rich = { ...createAdventureProfile(), starSand: 200 };
    const first = buyUpgrade(rich, 'wick');
    expect(first.bought).toBe(true);
    expect(first.profile.starSand).toBe(160);
    expect(upgradeLevel(first.profile, 'wick')).toBe(1);
    expect(nextUpgradeCost(first.profile, 'wick')).toBe(80);
  });

  it('stops at the last level', () => {
    let profile = { ...createAdventureProfile(), starSand: 10_000 };
    UPGRADES.chapter.costs.forEach(() => { profile = buyUpgrade(profile, 'chapter').profile; });
    expect(nextUpgradeCost(profile, 'chapter')).toBeNull();
    expect(buyUpgrade(profile, 'chapter').bought).toBe(false);
    expect(chapterDamageFor(profile, 14)).toBe(25);
  });

  it('turns levels into bigger health, lantern and chapter numbers', () => {
    const profile = { ...createAdventureProfile(), upgrades: { wick: 2, body: 1, chapter: 1 } };
    expect(maxLanternEnergyFor(profile, 100)).toBe(140);
    expect(maxHealthFor(profile, 100)).toBe(115);
    expect(chapterDamageFor(profile, 14)).toBe(18);
  });

  it('keeps upgrades in the save file', () => {
    const storage = memoryStorage();
    const profile = { ...createAdventureProfile(), starSand: 5, upgrades: { body: 2 } };
    saveAdventureProfile(profile, storage);
    expect(loadAdventureProfile(storage).upgrades).toEqual({ body: 2 });
  });

  it('lets one full journey afford roughly half of all upgrades, so a second journey still has goals', () => {
    const bossSand = NIGHT_STAR_SAND_REWARDS.reduce((sum, value) => sum + value, 0);
    const allUpgrades = Object.values(UPGRADES).reduce((sum, def) => sum + def.costs.reduce((a, b) => a + b, 0), 0);
    // 一趟旅程頭目給的星沙加上路上撿的（估計同量），約能買一半
    expect(bossSand * 2).toBeGreaterThan(allUpgrades * 0.35);
    expect(bossSand * 2).toBeLessThan(allUpgrades * 0.8);
  });
});
