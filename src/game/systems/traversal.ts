import { ACTION_RULES, COMBAT_FEEL } from '../data/actionTuning';

/**
 * 探索能力對移動的影響（純邏輯）。關卡資料的測試也用這裡的數字，
 * 確保「沒有能力就過不去、有了就過得去」。
 */
export interface MovementKit {
  airDash: boolean;
  doubleJump: boolean;
}

const GRAVITY = 1_100;
const WALK = ACTION_RULES.walkSpeed;

/** 單跳與二段跳能爬升的高度（px，主角腳底） */
export function maxRisePx(kit: MovementKit) {
  const first = ACTION_RULES.jumpVelocity ** 2 / (2 * GRAVITY);
  const second = kit.doubleJump ? ACTION_RULES.doubleJumpVelocity ** 2 / (2 * GRAVITY) : 0;
  return Math.floor(first + second);
}

/** 同一高度能跨過的最大缺口（px）：跳躍的滯空時間 × 走速，再加空中閃避的距離 */
export function maxGapPx(kit: MovementKit) {
  const up = -ACTION_RULES.jumpVelocity / GRAVITY;
  let airtime = up * 2;
  if (kit.doubleJump) {
    const secondUp = -ACTION_RULES.doubleJumpVelocity / GRAVITY;
    const height = maxRisePx(kit);
    airtime = up + secondUp + Math.sqrt((2 * height) / GRAVITY);
  }
  return Math.floor(airtime * WALK + (kit.airDash ? COMBAT_FEEL.dashDistancePx : 0));
}

export function canAirDash(grounded: boolean, airDashUsed: boolean, hasMistStep: boolean) {
  if (grounded) return true;
  return hasMistStep && !airDashUsed;
}

export function maxJumps(hasPaperKite: boolean) {
  return hasPaperKite ? 2 : 1;
}

export interface QuicksandZone {
  from: number;
  to: number;
  /** 深流沙：沒有沙行會整個陷下去（像掉坑一樣扣血送回） */
  deep: boolean;
}

export interface QuicksandEffect {
  speedMultiplier: number;
  jumpMultiplier: number;
  /** 每秒下陷多少 px；陷到 sinkLimitPx 就算掉下去 */
  sinkPxPerSecond: number;
}

export const QUICKSAND_SINK_LIMIT_PX = 70;

export function quicksandEffect(zone: QuicksandZone | null, hasSandWalk: boolean): QuicksandEffect {
  if (!zone || hasSandWalk) return { speedMultiplier: 1, jumpMultiplier: 1, sinkPxPerSecond: 0 };
  return zone.deep
    ? { speedMultiplier: 0.35, jumpMultiplier: 0.55, sinkPxPerSecond: 60 }
    : { speedMultiplier: 0.55, jumpMultiplier: 0.8, sinkPxPerSecond: 0 };
}

export function quicksandAt(zones: readonly QuicksandZone[], x: number) {
  return zones.find((zone) => x >= zone.from && x <= zone.to) ?? null;
}

/** 影偶：閃避中撞上裂牆（距離牆面 40px 內）就把牆撞碎 */
export function puppetBreaksWall(dashing: boolean, hasPuppet: boolean, playerFrontX: number, wallX: number, facing: number) {
  if (!dashing || !hasPuppet) return false;
  const distance = facing > 0 ? wallX - playerFrontX : playerFrontX - wallX;
  return distance >= -20 && distance <= 40;
}

export interface InkHook {
  x: number;
  y: number;
}

export const INK_LINE_RANGE_PX = 260;

/** 墨線：在空中找最近、在範圍內、而且在前方或上方的墨鉤 */
export function nearestInkHook(hooks: readonly InkHook[], x: number, y: number, hasInkLine: boolean) {
  if (!hasInkLine) return null;
  let best: InkHook | null = null;
  let bestDistance = Infinity;
  hooks.forEach((hook) => {
    const distance = Math.hypot(hook.x - x, hook.y - y);
    if (distance <= INK_LINE_RANGE_PX && hook.y < y + 20 && distance < bestDistance) {
      best = hook;
      bestDistance = distance;
    }
  });
  return best as InkHook | null;
}

/** 從墨鉤放開時的速度：往鉤子的方向甩出去，並帶一點向上 */
export function inkLineLaunch(fromX: number, fromY: number, hook: InkHook) {
  const dx = hook.x - fromX;
  const dy = hook.y - fromY;
  const length = Math.max(1, Math.hypot(dx, dy));
  const speed = 720;
  return { vx: (dx / length) * speed, vy: Math.min(-380, (dy / length) * speed) };
}

export interface WaterPool {
  from: number;
  to: number;
  /** 水底離地面多深（px） */
  depth: number;
}

/** 星潛：有能力時水池有底可以游；沒有就跟掉坑一樣 */
export function waterPassable(hasStarDive: boolean) {
  return hasStarDive;
}
