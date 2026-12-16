import { ENCOUNTERS } from '../data/enemies';
import { STARTER_DECK, type Card } from './combat';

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

export const PROFILE_STORAGE_KEY = 'thousand-nights-profile-v1';
export const CHECKPOINT_STORAGE_KEY = 'thousand-nights-checkpoint-v1';
export const STONE_GATE_CHAPTER_ID = 'stone-gate-breath';
export function createAdventureProfile(): AdventureProfile {
  return {
    version: 1, starSand: 0, completedRuns: 0, bossWins: 0,
    claimedRewardIds: [], qSkillUnlocked: false, unlockedChapters: [],
  };
}

export function unlockQSkill(profile: AdventureProfile): AdventureProfile {
  return profile.qSkillUnlocked ? profile : { ...profile, qSkillUnlocked: true };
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
