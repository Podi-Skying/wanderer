import { ENCOUNTERS, ENCOUNTER_STAR_SAND_REWARDS } from '../data/enemies';
import { STARTER_DECK, type Card, type CardEffect } from './combat';

export type AdventureStatus = 'active' | 'victory' | 'defeat';

export interface AdventureRun {
  runId: string;
  seed: number;
  stageIndex: number;
  playerHealth: number;
  maxPlayerHealth: number;
  deck: Card[];
  earnedStarSand: number;
  earnedCurrency?: number;
  claimedRewardIds: string[];
  checkpoint?: { x: number; y: number; lanternEnergy: number };
  status: AdventureStatus;
  /** 七夜旅程（NightScene）目前在第幾夜，0 起算；見 systems/journey.ts */
  nightIndex?: number;
  /** 打倒頭目得到的探索能力 */
  abilities?: string[];
  /** 上次點燈之後撿到、還沒收好的星沙；見 systems/lostSand.ts */
  carriedSand?: number;
  /** 倒下時留在原地的星沙 */
  lostSand?: { nightIndex: number; x: number; amount: number };
}

export interface AdventureCheckpoint {
  version: 1;
  run: AdventureRun;
  profile: AdventureProfile;
}

export interface AdventureProfile {
  version: 1;
  starSand: number;
  currency?: number;
  completedRuns: number;
  bossWins: number;
  claimedRewardIds: string[];
  qSkillUnlocked: boolean;
  unlockedChapters: string[];
  /** 燈臺修繕的等級；見 systems/upgrades.ts */
  upgrades?: Partial<Record<'wick' | 'body' | 'chapter', number>>;
}

export interface VictoryReceipt {
  run: AdventureRun;
  profile: AdventureProfile;
  reward: number;
}

export const PROFILE_STORAGE_KEY = 'thousand-nights-profile-v1';
export const CHECKPOINT_STORAGE_KEY = 'thousand-nights-checkpoint-v1';
export const STONE_GATE_CHAPTER_ID = 'stone-gate-breath';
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
  return {
    version: 1, starSand: 0, completedRuns: 0, bossWins: 0,
    claimedRewardIds: [], qSkillUnlocked: false, unlockedChapters: [],
  };
}

export function unlockQSkill(profile: AdventureProfile): AdventureProfile {
  return profile.qSkillUnlocked ? profile : { ...profile, qSkillUnlocked: true };
}

export function unlockStoryChapter(profile: AdventureProfile, chapterId: string): AdventureProfile {
  return profile.unlockedChapters.includes(chapterId)
    ? profile
    : { ...profile, unlockedChapters: [...profile.unlockedChapters, chapterId] };
}

export function createAdventureRun(runId = makeRunId(), seed = makeSeed()): AdventureRun {
  return {
    runId,
    seed: seed >>> 0,
    stageIndex: 0,
    playerHealth: 100,
    maxPlayerHealth: 100,
    deck: STARTER_DECK.map((card) => ({ ...card, effects: card.effects.map((effect) => ({ ...effect })) })),
    earnedStarSand: 0,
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
  const reward = alreadyClaimed ? 0 : ENCOUNTER_STAR_SAND_REWARDS[run.stageIndex];
  const stageIsFinal = run.stageIndex === ENCOUNTERS.length - 1;
  const nextRun: AdventureRun = {
    ...run,
    playerHealth: Math.max(0, Math.min(run.maxPlayerHealth, remainingHealth)),
    earnedStarSand: adventureRunStarSand(run) + reward,
    claimedRewardIds: run.claimedRewardIds.includes(rewardId)
      ? run.claimedRewardIds
      : [...run.claimedRewardIds, rewardId],
    status: stageIsFinal ? 'victory' : 'active',
  };
  const nextProfile: AdventureProfile = {
    ...profile,
    starSand: profile.starSand + reward,
    claimedRewardIds: profile.claimedRewardIds.includes(rewardId)
      ? profile.claimedRewardIds
      : [...profile.claimedRewardIds, rewardId],
    completedRuns: stageIsFinal && !alreadyClaimed ? profile.completedRuns + 1 : profile.completedRuns,
    bossWins: ENCOUNTERS[run.stageIndex].isBoss && !alreadyClaimed ? profile.bossWins + 1 : profile.bossWins,
  };

  return { run: nextRun, profile: nextProfile, reward };
}

export function recordAdventureDefeat(run: AdventureRun): AdventureRun {
  return run.status === 'active' ? { ...run, playerHealth: 0, status: 'defeat' } : run;
}

export function collectStarSand(run: AdventureRun, profile: AdventureProfile, amount: number) {
  const starSand = Math.floor(amount);
  if (run.status !== 'active' || !Number.isFinite(amount) || starSand <= 0) {
    return { run, profile, starSand: 0 };
  }
  return {
    run: { ...run, earnedStarSand: adventureRunStarSand(run) + starSand },
    profile: { ...profile, starSand: profile.starSand + starSand },
    starSand,
  };
}

function adventureRunStarSand(run: AdventureRun) {
  return run.earnedStarSand ?? run.earnedCurrency ?? 0;
}

export function advanceAdventure(run: AdventureRun): AdventureRun {
  if (run.status !== 'active' || run.stageIndex >= ENCOUNTERS.length - 1) return run;
  return { ...run, stageIndex: run.stageIndex + 1, checkpoint: undefined };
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
    return normalizeAdventureProfile(value);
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

export function saveAdventureCheckpoint(
  run: AdventureRun,
  profile: AdventureProfile,
  storage: Storage | undefined = getStorage(),
) {
  if (!storage || run.status !== 'active') return false;
  try {
    storage.setItem(CHECKPOINT_STORAGE_KEY, JSON.stringify({ version: 1, run, profile } satisfies AdventureCheckpoint));
    return true;
  } catch {
    return false;
  }
}

export function loadAdventureCheckpoint(storage: Storage | undefined = getStorage()): AdventureCheckpoint | null {
  if (!storage) return null;
  try {
    const value: unknown = JSON.parse(storage.getItem(CHECKPOINT_STORAGE_KEY) ?? 'null');
    if (!value || typeof value !== 'object') return null;
    const checkpoint = value as Partial<AdventureCheckpoint>;
    if (checkpoint.version !== 1 || !isAdventureRun(checkpoint.run) || !isAdventureProfile(checkpoint.profile)) return null;
    return {
      version: 1,
      run: normalizeAdventureRun(checkpoint.run),
      profile: normalizeAdventureProfile(checkpoint.profile),
    };
  } catch {
    return null;
  }
}

export function clearAdventureCheckpoint(storage: Storage | undefined = getStorage()) {
  if (!storage) return false;
  try {
    storage.removeItem(CHECKPOINT_STORAGE_KEY);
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
  const profile = value as Partial<AdventureProfile> & { currency?: number };
  return profile.version === 1
    && Number.isFinite(profile.starSand ?? profile.currency) && (profile.starSand ?? profile.currency ?? -1) >= 0
    && Number.isFinite(profile.completedRuns) && (profile.completedRuns ?? -1) >= 0
    && Number.isFinite(profile.bossWins) && (profile.bossWins ?? -1) >= 0
    && (profile.qSkillUnlocked === undefined || typeof profile.qSkillUnlocked === 'boolean')
    && (profile.unlockedChapters === undefined || (Array.isArray(profile.unlockedChapters) && profile.unlockedChapters.every((id) => typeof id === 'string')))
    && Array.isArray(profile.claimedRewardIds)
    && profile.claimedRewardIds.every((id) => typeof id === 'string');
}

function isAdventureRun(value: unknown): value is AdventureRun {
  if (!value || typeof value !== 'object') return false;
  const run = value as Partial<AdventureRun> & { earnedCurrency?: number };
  const checkpoint = run.checkpoint;
  const validCheckpoint = checkpoint === undefined || (
    Number.isFinite(checkpoint.x) && Number.isFinite(checkpoint.y)
    && Number.isFinite(checkpoint.lanternEnergy) && checkpoint.lanternEnergy >= 0
  );
  return typeof run.runId === 'string'
    && Number.isFinite(run.seed)
    && Number.isInteger(run.stageIndex) && (run.stageIndex ?? -1) >= 0 && (run.stageIndex ?? Infinity) < ENCOUNTERS.length
    && Number.isFinite(run.playerHealth) && (run.playerHealth ?? -1) >= 0
    && Number.isFinite(run.maxPlayerHealth) && (run.maxPlayerHealth ?? 0) > 0
    && Array.isArray(run.deck)
    && Number.isFinite(run.earnedStarSand ?? run.earnedCurrency) && (run.earnedStarSand ?? run.earnedCurrency ?? -1) >= 0
    && Array.isArray(run.claimedRewardIds)
    && validCheckpoint
    && run.status === 'active';
}

function normalizeUpgrades(value: AdventureProfile['upgrades']): AdventureProfile['upgrades'] {
  if (!value || typeof value !== 'object') return undefined;
  const result: NonNullable<AdventureProfile['upgrades']> = {};
  (['wick', 'body', 'chapter'] as const).forEach((id) => {
    const level = value[id];
    if (Number.isInteger(level) && (level ?? 0) > 0) result[id] = Math.min(level as number, 6);
  });
  return Object.keys(result).length > 0 ? result : undefined;
}

function normalizeAdventureProfile(value: AdventureProfile): AdventureProfile {
  const legacyProfile = value as AdventureProfile & { currency?: number };
  return {
    version: 1,
    starSand: legacyProfile.starSand ?? legacyProfile.currency ?? 0,
    completedRuns: value.completedRuns,
    bossWins: value.bossWins,
    claimedRewardIds: [...value.claimedRewardIds],
    qSkillUnlocked: value.qSkillUnlocked === true,
    unlockedChapters: [...(value.unlockedChapters ?? [])],
    upgrades: normalizeUpgrades(value.upgrades),
  };
}

function normalizeAdventureRun(value: AdventureRun): AdventureRun {
  const legacyRun = value as AdventureRun & { earnedCurrency?: number };
  return {
    ...value,
    earnedStarSand: legacyRun.earnedStarSand ?? legacyRun.earnedCurrency ?? 0,
    earnedCurrency: undefined,
    checkpoint: value.checkpoint ? { ...value.checkpoint } : undefined,
  };
}
