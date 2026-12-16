import type { AdventureProfile, AdventureRun } from './adventure';

/**
 * 七夜旅程的進度（設計文件第 6 節）。
 * 每打倒一位說書人故事裡的頭目，就得到一個新的探索能力，下一夜的路會需要它。
 */
export type AbilityId = 'mistStep' | 'sandWalk' | 'puppetThrust' | 'paperKite' | 'starDive' | 'inkLine';

export interface AbilityDefinition {
  id: AbilityId;
  name: string;
  /** 得到時畫面上的說明 */
  hint: string;
}

export const ABILITIES: Record<AbilityId, AbilityDefinition> = {
  mistStep: { id: 'mistStep', name: '霧行', hint: '霧行　・　在空中也能按 Shift 閃避一次' },
  sandWalk: { id: 'sandWalk', name: '沙行', hint: '沙行　・　走過流沙不會下陷' },
  puppetThrust: { id: 'puppetThrust', name: '影偶', hint: '影偶　・　閃避撞上裂牆，可以把牆撞碎' },
  paperKite: { id: 'paperKite', name: '紙鳶', hint: '紙鳶　・　在空中再按一次跳躍，二段跳' },
  starDive: { id: 'starDive', name: '星潛', hint: '星潛　・　可以潛進水裡游過去' },
  inkLine: { id: 'inkLine', name: '墨線', hint: '墨線　・　空中靠近墨鉤時按 E，把自己拉過去' },
};

export const NIGHT_COUNT = 7;

/** 每夜打倒頭目時給的星沙 */
export const NIGHT_STAR_SAND_REWARDS: readonly number[] = [30, 35, 40, 45, 50, 55, 80];

/** 舊存檔（只有 stageIndex）換算成第幾夜：stageIndex 0、1 是第 1 夜，之後都從第 2 夜接上 */
export function nightIndexOf(run: AdventureRun): number {
  if (Number.isInteger(run.nightIndex) && (run.nightIndex ?? -1) >= 0) {
    return Math.min(NIGHT_COUNT - 1, run.nightIndex as number);
  }
  return run.stageIndex >= 2 ? 1 : 0;
}

export function abilitiesOf(run: AdventureRun): AbilityId[] {
  const known = new Set(Object.keys(ABILITIES));
  return (run.abilities ?? []).filter((id): id is AbilityId => known.has(id));
}

export function hasAbility(run: AdventureRun, id: AbilityId) {
  return abilitiesOf(run).includes(id);
}

export function grantAbility(run: AdventureRun, id: AbilityId): AdventureRun {
  return hasAbility(run, id) ? run : { ...run, abilities: [...abilitiesOf(run), id] };
}

export interface NightCompletion {
  run: AdventureRun;
  profile: AdventureProfile;
  reward: number;
  journeyComplete: boolean;
}

/**
 * 打倒第 nightIndex 夜的頭目：發星沙（同一趟旅程只發一次）、給能力、前進到下一夜。
 * 第 7 夜結束時旅程完成（status = victory）。
 */
export function completeNight(
  run: AdventureRun,
  profile: AdventureProfile,
  nightIndex: number,
  remainingHealth: number,
  ability: AbilityId | null,
  chapterId: string | null,
): NightCompletion {
  if (run.status !== 'active' || nightIndex !== nightIndexOf(run)) {
    return { run, profile, reward: 0, journeyComplete: run.status === 'victory' };
  }
  const rewardId = `${run.runId}:night-${nightIndex + 1}`;
  const alreadyClaimed = run.claimedRewardIds.includes(rewardId) || profile.claimedRewardIds.includes(rewardId);
  const reward = alreadyClaimed ? 0 : NIGHT_STAR_SAND_REWARDS[nightIndex] ?? 0;
  const isFinal = nightIndex >= NIGHT_COUNT - 1;
  let nextRun: AdventureRun = {
    ...run,
    playerHealth: Math.max(60, Math.min(run.maxPlayerHealth, remainingHealth)),
    earnedStarSand: (run.earnedStarSand ?? 0) + reward,
    claimedRewardIds: run.claimedRewardIds.includes(rewardId) ? run.claimedRewardIds : [...run.claimedRewardIds, rewardId],
    nightIndex: isFinal ? nightIndex : nightIndex + 1,
    checkpoint: undefined,
    status: isFinal ? 'victory' : 'active',
  };
  if (ability) nextRun = grantAbility(nextRun, ability);
  let nextProfile: AdventureProfile = {
    ...profile,
    starSand: profile.starSand + reward,
    claimedRewardIds: profile.claimedRewardIds.includes(rewardId) ? profile.claimedRewardIds : [...profile.claimedRewardIds, rewardId],
    bossWins: alreadyClaimed ? profile.bossWins : profile.bossWins + 1,
    completedRuns: isFinal && !alreadyClaimed ? profile.completedRuns + 1 : profile.completedRuns,
  };
  if (chapterId && !nextProfile.unlockedChapters.includes(chapterId)) {
    nextProfile = { ...nextProfile, unlockedChapters: [...nextProfile.unlockedChapters, chapterId] };
  }
  return { run: nextRun, profile: nextProfile, reward, journeyComplete: isFinal };
}
