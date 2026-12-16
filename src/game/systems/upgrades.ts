import type { AdventureProfile } from './adventure';

/**
 * 燈臺修繕：在點亮的燈臺花星沙升級。升級記在旅人身上，下一趟旅程也保留。
 * 篇章（新能力）只能打倒頭目得到，不能用星沙買。
 */
export type UpgradeId = 'wick' | 'body' | 'chapter';

export interface UpgradeDefinition {
  id: UpgradeId;
  name: string;
  effect: string;
  costs: readonly number[];
}

export const UPGRADES: Record<UpgradeId, UpgradeDefinition> = {
  wick: { id: 'wick', name: '燈芯', effect: '燈火上限 +20，舉燈撐得更久', costs: [40, 80, 130, 190] },
  body: { id: 'body', name: '燈身', effect: '生命上限 +15', costs: [50, 95, 150, 210] },
  chapter: { id: 'chapter', name: '篇章墨', effect: '星火與篇章技傷害 +25%', costs: [60, 110, 170] },
};

export const UPGRADE_ORDER: readonly UpgradeId[] = ['wick', 'body', 'chapter'];

export function upgradeLevel(profile: AdventureProfile, id: UpgradeId) {
  const level = profile.upgrades?.[id] ?? 0;
  return Number.isInteger(level) && level > 0 ? Math.min(level, UPGRADES[id].costs.length) : 0;
}

export function nextUpgradeCost(profile: AdventureProfile, id: UpgradeId) {
  return UPGRADES[id].costs[upgradeLevel(profile, id)] ?? null;
}

export function buyUpgrade(profile: AdventureProfile, id: UpgradeId) {
  const cost = nextUpgradeCost(profile, id);
  if (cost === null || profile.starSand < cost) return { profile, bought: false as const, cost };
  return {
    profile: {
      ...profile,
      starSand: profile.starSand - cost,
      upgrades: { ...profile.upgrades, [id]: upgradeLevel(profile, id) + 1 },
    },
    bought: true as const,
    cost,
  };
}

export function maxLanternEnergyFor(profile: AdventureProfile, base: number) {
  return base + upgradeLevel(profile, 'wick') * 20;
}

export function maxHealthFor(profile: AdventureProfile, base: number) {
  return base + upgradeLevel(profile, 'body') * 15;
}

export function chapterDamageFor(profile: AdventureProfile, base: number) {
  return Math.round(base * (1 + upgradeLevel(profile, 'chapter') * 0.25));
}
