import { COMBAT_FEEL } from './actionTuning';
import type { EnemyArchetype } from '../systems/enemyBrain';

/**
 * 第 1 夜「霧林邊境」垂直切片的關卡資料（設計文件第 4、7 節）。
 * 由左到右五個教學房間 → 莫倫燈臺 → 提燈蛾與夜殼草偶 → 頭目前燈臺 → 石門守像。
 * 所有座標都是世界座標（px），地面頂端 GROUND_TOP。
 */
export const NIGHT_ONE = {
  width: 6_400,
  groundTop: 600,
  heroStartX: 160,
  /** 頭目競技場：攝影機鎖在這一段，入口在玩家走過 arenaGateX 後關上 */
  arenaLeft: 5_120,
  arenaRight: 6_400,
  arenaGateX: 5_180,
  bossX: 6_020,
  /** 戰勝後點亮的石門 */
  stoneGateX: 6_250,
} as const;

/** 地面段（中間的缺口就是坑） */
export const GROUND_SEGMENTS: readonly { from: number; to: number }[] = [
  { from: 0, to: 900 },
  // 房間 1：跳過去的小坑 900–1_040
  { from: 1_040, to: 2_620 },
  // 房間 4：斷路 2_620–3_220（比跳躍＋二段跳＋閃避還寬），只能踩舉燈現形的沙文平台
  { from: 3_220, to: 6_400 },
];

/** 一般單向平台（從下面可以跳上去） */
export const LEDGES: readonly { x: number; y: number; width: number }[] = [
  { x: 1_900, y: 470, width: 180 },
  { x: 3_600, y: 460, width: 200 },
  { x: 3_880, y: 360, width: 160 },
  { x: 4_560, y: 470, width: 180 },
];

/** 沙文平台：只有舉燈時（以及放開後 2 秒內）才看得見、踩得到 */
export const VEILED_PLATFORMS: readonly { x: number; y: number; width: number }[] = [
  { x: 2_690, y: 530, width: 130 },
  { x: 2_880, y: 480, width: 130 },
  { x: 3_060, y: 520, width: 130 },
];

/** 荊棘列：伸出時碰到會受傷，閃避的無敵時間可以穿過去 */
export const THORN_ROWS: readonly { x: number; width: number }[] = [
  { x: 1_450, width: 110 },
  { x: 4_180, width: 90 },
];

export const THORN_CYCLE = { outMs: 1_600, inMs: 700, damage: 10 } as const;

/** 荊棘目前是否伸出（純函式，方便測試） */
export function thornsOut(now: number, offsetMs = 0) {
  const period = THORN_CYCLE.outMs + THORN_CYCLE.inMs;
  const t = ((now + offsetMs) % period + period) % period;
  return t < THORN_CYCLE.outMs;
}

/** 沙文平台是否實體化：舉燈中，或放開後還在 2 秒內 */
export function veiledPlatformSolid(raised: boolean, lastRaisedAt: number, now: number) {
  return raised || now - lastRaisedAt <= COMBAT_FEEL.veiledPlatformLingerMs;
}

export interface LampStandDefinition {
  id: string;
  x: number;
  name: string;
  /** 第一次點燈時說的話（只出現一次） */
  lines: readonly string[];
}

export const LAMP_STANDS: readonly LampStandDefinition[] = [
  {
    id: 'moren-lamp', x: 3_400, name: '守林人莫倫的燈臺',
    lines: [
      '莫倫：「白貓，你也是從沙城那邊被夜吹過來的吧。」',
      '莫倫：「燈臺會記住你走到哪。倒下了，燈會帶你回來。」',
      '莫倫：「前面的蛾會撲向舉起的燈，別一直舉著。」',
    ],
  },
  {
    id: 'gate-lamp', x: 4_860, name: '石門前的燈臺',
    lines: ['說書人的字跡刻在燈座上：「守門的石頭，只怕光照進它的心。」'],
  },
];

export interface TutorialHint {
  x: number;
  text: string;
  padText: string;
}

/** 走到這些位置時在畫面下方出現一次的操作提示 */
export const TUTORIAL_HINTS: readonly TutorialHint[] = [
  { x: 520, text: 'Space 跳躍　・　按久一點跳得更高', padText: 'A 跳躍　・　按久一點跳得更高' },
  { x: 1_250, text: 'Shift 閃避　・　閃避瞬間不會受傷，可以穿過荊棘', padText: 'LB 閃避　・　閃避瞬間不會受傷，可以穿過荊棘' },
  { x: 1_850, text: 'X 提燈斬　・　連按三下打出三段連擊', padText: 'X 提燈斬　・　連按三下打出三段連擊' },
  { x: 2_450, text: '按住 V 舉燈　・　燈光會照出沙文鋪成的路', padText: '按住 RT 舉燈　・　燈光會照出沙文鋪成的路' },
  { x: 4_300, text: '有夜殼的敵人打不動　・　舉燈照它 1.2 秒，殼就會碎', padText: '有夜殼的敵人打不動　・　舉燈照它 1.2 秒，殼就會碎' },
];

export const STRAW_DOLL: EnemyArchetype = {
  id: 'fog-straw-doll', name: '霧林草偶', maxHealth: 42,
  patrolSpeed: 55, chaseSpeed: 120, aggroRange: 420, attackRange: 120, hitReach: 130,
  windupMs: 520, recoverMs: 650, attackDamage: 10, contactDamage: 6, lungePx: 46,
  shelled: false, hitStaggerMs: 260, lampShards: 1, starSand: 3,
};

export const SHELLED_STRAW_DOLL: EnemyArchetype = {
  ...STRAW_DOLL,
  id: 'mist-shelled-doll', name: '霧殼草偶', maxHealth: 70,
  chaseSpeed: 100, windupMs: 640, attackDamage: 14, lungePx: 60,
  shelled: true, hitStaggerMs: 180, lampShards: 2, starSand: 6,
};

export interface EnemySpawn {
  archetype: EnemyArchetype;
  x: number;
  homeLeft: number;
  homeRight: number;
  scale: number;
}

export const ENEMY_SPAWNS: readonly EnemySpawn[] = [
  { archetype: STRAW_DOLL, x: 2_250, homeLeft: 2_080, homeRight: 2_520, scale: 1 },
  { archetype: STRAW_DOLL, x: 3_760, homeLeft: 3_560, homeRight: 4_100, scale: 1 },
  { archetype: SHELLED_STRAW_DOLL, x: 4_500, homeLeft: 4_320, homeRight: 4_760, scale: 1.25 },
];

export const MOTH_SPAWNS: readonly { x: number; y: number }[] = [
  { x: 3_520, y: 380 },
  { x: 4_020, y: 300 },
];

export const MOTH = { health: 12, contactDamage: 8, starSand: 2 } as const;

export const BOSS_LINES = {
  intro: ['石門守像：「……燈。又是一盞想穿過門的燈。」', '石門守像：「說書人沒說完的故事，不准任何人讀下去。」'],
  phaseTwo: '石門守像的門心長出夜殼　・　舉燈照它',
  phaseThree: '石門守像：「門……要塌了……」',
  ending: [
    '燈火照進石門的縫，門上的沙文一行一行亮起來。',
    '說書人的字：「第一夜，白貓穿過了霧。門後的路，通往停在第一千夜的沙城。」',
    '獲得篇章　《石門之息》',
  ],
} as const;
