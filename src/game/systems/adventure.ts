import { ENCOUNTERS, ENCOUNTER_REWARDS } from '../data/enemies';
import { STARTER_DECK, type Card, type CardEffect } from './combat';

export type AdventureStatus = 'active' | 'victory' | 'defeat';

export interface AdventureRun {
  runId: string;
  seed: number;
  stageIndex: number;
  playerHealth: number;
  maxPlayerHealth: number;
  deck: Card[];
  earnedCurrency: number;
  claimedRewardIds: string[];
  status: AdventureStatus;
}

export interface AdventureProfile {
  version: 1;
  currency: number;
  completedRuns: number;
  bossWins: number;
  claimedRewardIds: string[];
}

export interface VictoryReceipt {
  run: AdventureRun;
  profile: AdventureProfile;
  reward: number;
}

export const PROFILE_STORAGE_KEY = 'thousand-nights-profile-v1';
export const ADVENTURE_CARD_REWARDS: Card[] = [
  {
    id: 'reward-mooncut', name: '月弧斬', kind: 'attack', cost: 2,
    effects: [{ type: 'damage', amount: 17 }], description: '造成 17 點傷害',
  },
  {
    id: 'reward-moonveil', name: '月幕護符', kind: 'defense', cost: 2,
    effects: [{ type: 'shield', amount: 22 }], description: '獲得 22 點護盾',
  },
  {
    id: 'reward-lantern-memory', name: '燈下回憶', kind: 'draw', cost: 1,
    effects: [{ type: 'draw', amount: 1 }, { type: 'heal', amount: 4 }], description: '抽取 1 張牌，恢復 4 點生命',
  },
];

export function createAdventureProfile(): AdventureProfile {
  return { version: 1, currency: 0, completedRuns: 0, bossWins: 0, claimedRewardIds: [] };
}

export function createAdventureRun(runId = makeRunId(), seed = makeSeed()): AdventureRun {
  return {
    runId,
    seed: seed >>> 0,
    stageIndex: 0,
    playerHealth: 100,
    maxPlayerHealth: 100,
    deck: STARTER_DECK.map((card) => ({ ...card, effects: card.effects.map((effect) => ({ ...effect })) })),
    earnedCurrency: 0,
    claimedRewardIds: [],
    status: 'active',
  };
}

function makeRunId() {
  return `night-${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 8)}`;
}

function makeSeed() {
  return Math.floor(Math.random() * 0xffff_ffff) >>> 0;
}

export function recordEncounterVictory(
  run: AdventureRun,
  profile: AdventureProfile,
  remainingHealth: number,
): VictoryReceipt {
  if (run.status !== 'active' || !ENCOUNTERS[run.stageIndex]) return { run, profile, reward: 0 };

  const rewardId = `${run.runId}:${ENCOUNTERS[run.stageIndex].id}`;
  const alreadyClaimed = run.claimedRewardIds.includes(rewardId) || profile.claimedRewardIds.includes(rewardId);
  const reward = alreadyClaimed ? 0 : ENCOUNTER_REWARDS[run.stageIndex];
  const stageIsFinal = run.stageIndex === ENCOUNTERS.length - 1;
  const nextRun: AdventureRun = {
    ...run,
    playerHealth: Math.max(0, Math.min(run.maxPlayerHealth, remainingHealth)),
    earnedCurrency: run.earnedCurrency + reward,
    claimedRewardIds: run.claimedRewardIds.includes(rewardId)
      ? run.claimedRewardIds
      : [...run.claimedRewardIds, rewardId],
    status: stageIsFinal ? 'victory' : 'active',
  };
  const nextProfile: AdventureProfile = {
    ...profile,
    currency: profile.currency + reward,
    claimedRewardIds: profile.claimedRewardIds.includes(rewardId)
      ? profile.claimedRewardIds
      : [...profile.claimedRewardIds, rewardId],
    completedRuns: stageIsFinal && !alreadyClaimed ? profile.completedRuns + 1 : profile.completedRuns,
    bossWins: stageIsFinal && !alreadyClaimed ? profile.bossWins + 1 : profile.bossWins,
  };

  return { run: nextRun, profile: nextProfile, reward };
}

export function recordAdventureDefeat(run: AdventureRun): AdventureRun {
  return run.status === 'active' ? { ...run, playerHealth: 0, status: 'defeat' } : run;
}

export function collectAdventureCoins(run: AdventureRun, profile: AdventureProfile, amount: number) {
  const coins = Math.floor(amount);
  if (run.status !== 'active' || !Number.isFinite(amount) || coins <= 0) {
    return { run, profile, coins: 0 };
  }
  return {
    run: { ...run, earnedCurrency: run.earnedCurrency + coins },
    profile: { ...profile, currency: profile.currency + coins },
    coins,
  };
}

export function advanceAdventure(run: AdventureRun): AdventureRun {
  if (run.status !== 'active' || run.stageIndex >= ENCOUNTERS.length - 1) return run;
  return { ...run, stageIndex: run.stageIndex + 1 };
}

export function addRewardCard(run: AdventureRun, card: Card): AdventureRun {
  if (run.status !== 'active') return run;
  const uniqueId = `${run.runId}:${run.stageIndex}:${card.id}`;
  if (run.deck.some((item) => item.id === uniqueId)) return run;
  return {
    ...run,
    deck: [...run.deck, { ...card, id: uniqueId, effects: card.effects.map((effect) => ({ ...effect })) }],
  };
}

function upgradeEffect(effect: CardEffect): CardEffect {
  if (effect.type === 'damage') return { ...effect, amount: effect.amount + 4 };
  if (effect.type === 'shield') return { ...effect, amount: effect.amount + 5 };
  if (effect.type === 'draw') return { ...effect, amount: effect.amount + 1 };
  return { ...effect, amount: effect.amount + 4 };
}

export function upgradeDeckCard(run: AdventureRun, cardId: string): AdventureRun {
  if (run.status !== 'active') return run;
  const card = run.deck.find((item) => item.id === cardId);
  if (!card) return run;
  const upgradeLevel = (card.upgradeLevel ?? 0) + 1;
  const baseName = card.name.replace(/ 強化\d+$/, '');
  const effects = card.effects.map(upgradeEffect);
  const description = effects.map((effect) => {
    if (effect.type === 'damage') return `造成 ${effect.amount} 點傷害`;
    if (effect.type === 'shield') return `獲得 ${effect.amount} 點護盾`;
    if (effect.type === 'draw') return `抽取 ${effect.amount} 張牌`;
    return `恢復 ${effect.amount} 點生命`;
  }).join('，');
  const upgraded: Card = { ...card, name: `${baseName} 強化${upgradeLevel}`, effects, description, upgradeLevel };
  return { ...run, deck: run.deck.map((item) => item.id === cardId ? upgraded : item) };
}

export function healAdventureRun(run: AdventureRun, amount: number): AdventureRun {
  if (run.status !== 'active' || amount <= 0) return run;
  return { ...run, playerHealth: Math.min(run.maxPlayerHealth, run.playerHealth + amount) };
}

export function loadAdventureProfile(storage: Storage | undefined = getStorage()): AdventureProfile {
  if (!storage) return createAdventureProfile();
  try {
    const value: unknown = JSON.parse(storage.getItem(PROFILE_STORAGE_KEY) ?? 'null');
    if (!isAdventureProfile(value)) return createAdventureProfile();
    return value;
  } catch {
    return createAdventureProfile();
  }
}

export function saveAdventureProfile(profile: AdventureProfile, storage: Storage | undefined = getStorage()) {
  if (!storage) return false;
  try {
    storage.setItem(PROFILE_STORAGE_KEY, JSON.stringify(profile));
    return true;
  } catch {
    return false;
  }
}

function getStorage(): Storage | undefined {
  try {
    return typeof localStorage === 'undefined' ? undefined : localStorage;
  } catch {
    return undefined;
  }
}

function isAdventureProfile(value: unknown): value is AdventureProfile {
  if (!value || typeof value !== 'object') return false;
  const profile = value as Partial<AdventureProfile>;
  return profile.version === 1
    && Number.isFinite(profile.currency) && (profile.currency ?? -1) >= 0
    && Number.isFinite(profile.completedRuns) && (profile.completedRuns ?? -1) >= 0
    && Number.isFinite(profile.bossWins) && (profile.bossWins ?? -1) >= 0
    && Array.isArray(profile.claimedRewardIds)
    && profile.claimedRewardIds.every((id) => typeof id === 'string');
}
