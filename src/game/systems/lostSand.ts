import type { AdventureProfile, AdventureRun } from './adventure';

/**
 * 遺沙：上次點燈之後撿到的星沙還「沒收好」。
 * 倒下時這些星沙留在倒下的地方，走回去碰到就拿回來；
 * 拿回來之前又倒下，上一堆就散掉了。點燈或打倒頭目就收好。
 */
export interface LostSand {
  nightIndex: number;
  x: number;
  amount: number;
}

export const LOST_SAND_PICKUP_PX = 46;

export function carriedSandOf(run: AdventureRun) {
  const value = run.carriedSand ?? 0;
  return Number.isFinite(value) && value > 0 ? Math.floor(value) : 0;
}

/** 撿到星沙時呼叫：記下還沒收好的量 */
export function carrySand(run: AdventureRun, amount: number): AdventureRun {
  if (!Number.isFinite(amount) || amount <= 0) return run;
  return { ...run, carriedSand: carriedSandOf(run) + Math.floor(amount) };
}

/** 點燈或打倒頭目：身上的星沙收好了 */
export function settleSand(run: AdventureRun): AdventureRun {
  return carriedSandOf(run) === 0 ? run : { ...run, carriedSand: 0 };
}

/** 倒下：身上沒收好的星沙留在原地，取代上一堆遺沙 */
export function dropSandOnDeath(run: AdventureRun, profile: AdventureProfile, nightIndex: number, x: number) {
  const amount = Math.min(carriedSandOf(run), profile.starSand);
  const lostBefore = run.lostSand?.amount ?? 0;
  const nextRun: AdventureRun = {
    ...run,
    carriedSand: 0,
    earnedStarSand: Math.max(0, run.earnedStarSand - amount),
    lostSand: amount > 0 ? { nightIndex, x: Math.round(x), amount } : undefined,
  };
  return {
    run: nextRun,
    profile: amount > 0 ? { ...profile, starSand: profile.starSand - amount } : profile,
    dropped: amount,
    /** 上一堆還沒撿回就散掉的量 */
    scattered: lostBefore,
  };
}

export function lostSandHere(run: AdventureRun, nightIndex: number) {
  const lost = run.lostSand;
  if (!lost || lost.nightIndex !== nightIndex || !Number.isFinite(lost.x) || !(lost.amount > 0)) return null;
  return lost;
}

/** 碰到遺沙：拿回來，但還是要點燈才算收好 */
export function recoverLostSand(run: AdventureRun, profile: AdventureProfile) {
  const lost = run.lostSand;
  if (!lost || !(lost.amount > 0)) return { run, profile, recovered: 0 };
  return {
    run: {
      ...run,
      lostSand: undefined,
      carriedSand: carriedSandOf(run) + lost.amount,
      earnedStarSand: run.earnedStarSand + lost.amount,
    },
    profile: { ...profile, starSand: profile.starSand + lost.amount },
    recovered: lost.amount,
  };
}
