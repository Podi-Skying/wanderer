import type { BossDefinition } from '../systems/bossBrain';
import type { EnemyArchetype } from '../systems/enemyBrain';
import type { AbilityId } from '../systems/journey';
import { STONE_GATE_BOSS } from '../systems/stoneGateBoss';
import type { InkHook, QuicksandZone, WaterPool } from '../systems/traversal';
import {
  BOSS_LINES, ENEMY_SPAWNS, GROUND_SEGMENTS, LAMP_STANDS, LEDGES, MOTH_SPAWNS, NIGHT_ONE, SHELLED_STRAW_DOLL, STRAW_DOLL,
  THORN_ROWS, TUTORIAL_HINTS, VEILED_PLATFORMS, type LampStandDefinition, type TutorialHint,
} from './nightOneLevel';

/**
 * 七夜的關卡資料（設計文件第 6 節）。NightScene 讀這份資料蓋出整夜：
 * 地形、燈臺、敵人、說書人台詞、頭目與打倒頭目得到的探索能力。
 *
 * 美術在 Alpha 階段都是佔位：沿用霧林的背景圖，用每夜的色票改色調；
 * 敵人與頭目沿用現有的模型，用色調區分。Beta 再換成正式素材。
 */

export interface NightPalette {
  /** 背景底色 */
  sky: number;
  /** 遠景、中景圖的著色 */
  farTint: number;
  midTint: number;
  fogTint: number;
  ground: number;
  groundTop: number;
  groundLine: number;
  grass: number;
  ledge: number;
  ledgeLine: number;
  /** 頭目招式的顏色（落石、彈幕、波） */
  attack: number;
  /** 黑暗的濃度 */
  darkness: number;
}

export interface EnemyLook {
  texture: string;
  /** 顯示高度（px，scale 1 時） */
  height: number;
  tint?: number;
}

export interface NightEnemySpawn {
  archetype: EnemyArchetype;
  look: EnemyLook;
  x: number;
  homeLeft: number;
  homeRight: number;
  scale: number;
}

/** 實心方塊：高台要跳上去；breakable 是裂牆，只能用影偶撞碎 */
export interface SolidBlock {
  x: number;
  width: number;
  height: number;
  breakable: boolean;
}

export interface NightBossSetup {
  def: BossDefinition;
  look: EnemyLook;
  lines: {
    intro: readonly string[];
    phaseTwo: string;
    phaseThree: string;
    ending: readonly string[];
  };
}

export interface NightDefinition {
  index: number;
  id: string;
  /** 例：第二夜 */
  ordinal: string;
  area: string;
  storyteller: string;
  story: string;
  palette: NightPalette;
  width: number;
  groundTop: number;
  heroStartX: number;
  arenaLeft: number;
  arenaRight: number;
  arenaGateX: number;
  bossX: number;
  /** 打倒頭目後點亮的出口 */
  exitX: number;
  ground: readonly { from: number; to: number }[];
  ledges: readonly { x: number; y: number; width: number }[];
  veiled: readonly { x: number; y: number; width: number }[];
  thorns: readonly { x: number; width: number }[];
  quicksand: readonly QuicksandZone[];
  blocks: readonly SolidBlock[];
  pools: readonly WaterPool[];
  hooks: readonly InkHook[];
  lamps: readonly LampStandDefinition[];
  hints: readonly TutorialHint[];
  enemies: readonly NightEnemySpawn[];
  moths: readonly { x: number; y: number }[];
  boss: NightBossSetup;
  /** 打倒頭目得到的探索能力（第七夜沒有） */
  reward: AbilityId | null;
  chapterId: string | null;
}

// ───────────────────────── 敵人 ─────────────────────────

const DOLL_LOOK: EnemyLook = { texture: 'fog-straw-doll-model', height: 160 };
const GOBLIN_LOOK: EnemyLook = { texture: 'forest-goblin-model', height: 170 };
const HOUND_LOOK: EnemyLook = { texture: 'mist-hound-model', height: 150 };

function archetype(base: EnemyArchetype, overrides: Partial<EnemyArchetype>): EnemyArchetype {
  return { ...base, ...overrides };
}

const SAND_DOLL = archetype(STRAW_DOLL, { id: 'sand-doll', name: '沙紋草偶', maxHealth: 50, attackDamage: 11 });
const BELL_THIEF = archetype(STRAW_DOLL, {
  id: 'bell-thief', name: '駝鈴盜', maxHealth: 58, chaseSpeed: 150, windupMs: 480, attackDamage: 12, lungePx: 80, starSand: 4,
});
const SHADOW_PUPPET = archetype(STRAW_DOLL, {
  id: 'shadow-puppet', name: '斷線影偶', maxHealth: 64, chaseSpeed: 135, windupMs: 500, attackDamage: 13, lungePx: 90, starSand: 5,
});
const MASK_SELLER = archetype(SHELLED_STRAW_DOLL, {
  id: 'mask-seller', name: '換臉的人', maxHealth: 82, attackDamage: 15, starSand: 7,
});
const WELL_HOUND = archetype(STRAW_DOLL, {
  id: 'well-hound', name: '井影獵犬', maxHealth: 70, chaseSpeed: 175, aggroRange: 520, windupMs: 450,
  attackDamage: 14, lungePx: 120, starSand: 6,
});
const INK_SCRIBE = archetype(SHELLED_STRAW_DOLL, {
  id: 'ink-scribe', name: '墨字書僮', maxHealth: 90, windupMs: 560, attackDamage: 16, lungePx: 70, starSand: 8,
});
const SLEEPLESS_GUARD = archetype(SHELLED_STRAW_DOLL, {
  id: 'sleepless-guard', name: '未眠衛士', maxHealth: 110, chaseSpeed: 130, windupMs: 520, attackDamage: 18,
  lungePx: 90, starSand: 10,
});

function spawn(archetypeDef: EnemyArchetype, look: EnemyLook, x: number, range = 220, scale = 1): NightEnemySpawn {
  return { archetype: archetypeDef, look, x, homeLeft: x - range, homeRight: x + range, scale };
}

// ───────────────────────── 頭目 ─────────────────────────

const BELL_CAMEL_LORD: BossDefinition = {
  id: 'bell-camel-lord', name: '鈴駝之主', maxHealth: 520, phaseTwoAt: 0.6, phaseThreeAt: 0.3,
  awakeningMs: 1_500, roarMs: 1_100, kneelMs: 1_400, shellBreakMs: 1_200, shellRegrowMs: 5_000, shellInPhaseTwo: true,
  idleGapMs: [1_050, 880, 720], recoverMs: 700,
  attacks: {
    charge: { windupMs: [700, 620, 560], damage: [18, 20, 24], count: [1, 1, 1], reach: 0 },
    rockfall: { windupMs: [760, 720, 700], damage: [14, 14, 16], count: [3, 4, 5], reach: 0 },
    volley: { windupMs: [620, 560, 520], damage: [12, 12, 14], count: [3, 3, 5], reach: 0 },
  },
  patterns: [['charge', 'rockfall', 'charge', 'volley'], ['charge', 'volley', 'rockfall'], ['volley', 'charge', 'rockfall', 'charge']],
  bigMoves: ['charge'],
};

const HASHIM: BossDefinition = {
  id: 'hashim', name: '斷弦說書人哈希姆', maxHealth: 580, phaseTwoAt: 0.6, phaseThreeAt: 0.3,
  awakeningMs: 1_500, roarMs: 1_100, kneelMs: 1_400, shellBreakMs: 1_200, shellRegrowMs: 4_800, shellInPhaseTwo: true,
  idleGapMs: [1_000, 850, 700], recoverMs: 650,
  attacks: {
    volley: { windupMs: [600, 560, 500], damage: [13, 14, 15], count: [3, 4, 6], reach: 0 },
    mistWave: { windupMs: [680, 640, 600], damage: [17, 18, 20], count: [1, 1, 1], reach: 0 },
    charge: { windupMs: [660, 600, 540], damage: [18, 20, 22], count: [1, 1, 1], reach: 0 },
  },
  patterns: [['volley', 'charge', 'volley', 'mistWave'], ['charge', 'mistWave', 'volley'], ['volley', 'mistWave', 'charge', 'volley']],
  bigMoves: ['mistWave', 'charge'],
};

const MARA: BossDefinition = {
  id: 'mara', name: '千面商人瑪菈', maxHealth: 620, phaseTwoAt: 0.6, phaseThreeAt: 0.3,
  awakeningMs: 1_400, roarMs: 1_000, kneelMs: 1_300, shellBreakMs: 1_200, shellRegrowMs: 4_600, shellInPhaseTwo: true,
  idleGapMs: [980, 820, 680], recoverMs: 650,
  attacks: {
    volley: { windupMs: [580, 540, 480], damage: [13, 14, 16], count: [4, 5, 6], reach: 0 },
    charge: { windupMs: [620, 560, 500], damage: [19, 21, 24], count: [1, 1, 1], reach: 0 },
    slam: { windupMs: [520, 470, 420], damage: [20, 21, 24], count: [1, 1, 1], reach: 340 },
  },
  patterns: [['volley', 'slam', 'charge'], ['charge', 'volley', 'slam', 'volley'], ['slam', 'charge', 'volley', 'charge']],
  bigMoves: ['slam', 'charge'],
};

const NAILA: BossDefinition = {
  id: 'naila', name: '井底的歌者奈拉', maxHealth: 660, phaseTwoAt: 0.6, phaseThreeAt: 0.3,
  awakeningMs: 1_600, roarMs: 1_100, kneelMs: 1_400, shellBreakMs: 1_300, shellRegrowMs: 4_600, shellInPhaseTwo: true,
  idleGapMs: [960, 800, 660], recoverMs: 640,
  attacks: {
    mistWave: { windupMs: [640, 600, 540], damage: [18, 19, 22], count: [1, 1, 1], reach: 0 },
    volley: { windupMs: [560, 520, 460], damage: [13, 15, 16], count: [4, 5, 7], reach: 0 },
    rockfall: { windupMs: [740, 700, 660], damage: [15, 16, 18], count: [3, 4, 6], reach: 0 },
  },
  patterns: [['mistWave', 'volley', 'rockfall'], ['volley', 'mistWave', 'rockfall', 'volley'], ['rockfall', 'mistWave', 'volley', 'mistWave']],
  bigMoves: ['mistWave'],
};

const OLD_INK_MASTER: BossDefinition = {
  id: 'old-ink-master', name: '老墨師', maxHealth: 700, phaseTwoAt: 0.6, phaseThreeAt: 0.3,
  awakeningMs: 1_600, roarMs: 1_100, kneelMs: 1_300, shellBreakMs: 1_300, shellRegrowMs: 4_400, shellInPhaseTwo: true,
  idleGapMs: [940, 780, 640], recoverMs: 620,
  attacks: {
    rockfall: { windupMs: [720, 680, 640], damage: [16, 17, 19], count: [4, 5, 7], reach: 0 },
    volley: { windupMs: [560, 500, 450], damage: [14, 15, 17], count: [4, 5, 6], reach: 0 },
    slam: { windupMs: [500, 460, 420], damage: [21, 22, 26], count: [1, 1, 1], reach: 380 },
  },
  patterns: [['slam', 'rockfall', 'volley'], ['rockfall', 'slam', 'volley', 'slam'], ['volley', 'rockfall', 'slam', 'rockfall']],
  bigMoves: ['slam'],
};

const SLEEPLESS_KING: BossDefinition = {
  id: 'sleepless-king', name: '未眠之王', maxHealth: 900, phaseTwoAt: 0.6, phaseThreeAt: 0.3,
  awakeningMs: 2_000, roarMs: 1_300, kneelMs: 1_400, shellBreakMs: 1_400, shellRegrowMs: 4_200, shellInPhaseTwo: true,
  idleGapMs: [900, 760, 620], recoverMs: 600,
  attacks: {
    slam: { windupMs: [500, 460, 420], damage: [22, 24, 28], count: [1, 1, 1], reach: 380 },
    charge: { windupMs: [600, 540, 480], damage: [20, 22, 26], count: [1, 1, 1], reach: 0 },
    volley: { windupMs: [540, 500, 440], damage: [14, 16, 18], count: [5, 6, 7], reach: 0 },
    rockfall: { windupMs: [700, 660, 620], damage: [16, 18, 20], count: [4, 5, 7], reach: 0 },
    mistWave: { windupMs: [620, 580, 520], damage: [19, 21, 24], count: [1, 1, 1], reach: 0 },
  },
  patterns: [
    ['slam', 'volley', 'charge', 'rockfall'],
    ['mistWave', 'charge', 'volley', 'slam', 'rockfall'],
    ['charge', 'mistWave', 'slam', 'volley', 'rockfall', 'mistWave'],
  ],
  bigMoves: ['slam', 'mistWave', 'charge'],
};

// ───────────────────────── 共用小工具 ─────────────────────────

const G = 600;
const ARENA_WIDTH = 1_280;

function arena(width: number) {
  return {
    width,
    groundTop: G,
    heroStartX: 160,
    arenaLeft: width - ARENA_WIDTH,
    arenaRight: width,
    arenaGateX: width - ARENA_WIDTH + 60,
    bossX: width - 380,
    exitX: width - 150,
  };
}

function lamp(id: string, x: number, name: string, lines: readonly string[]): LampStandDefinition {
  return { id, x, name, lines };
}

function hint(x: number, text: string, padText = text): TutorialHint {
  return { x, text, padText };
}

// ───────────────────────── 七夜 ─────────────────────────

const NIGHT_1: NightDefinition = {
  index: 0, id: 'mist-forest', ordinal: '第一夜', area: '霧林邊境', storyteller: '守林人莫倫', story: '霧中的石門',
  palette: {
    sky: 0x0b1418, farTint: 0xffffff, midTint: 0xffffff, fogTint: 0xffffff,
    ground: 0x141c1c, groundTop: 0x24332e, groundLine: 0x6f8f74, grass: 0x557563,
    ledge: 0x2c2a24, ledgeLine: 0xa99062, attack: 0x8d918a, darkness: 0.58,
  },
  width: NIGHT_ONE.width,
  groundTop: NIGHT_ONE.groundTop,
  heroStartX: NIGHT_ONE.heroStartX,
  arenaLeft: NIGHT_ONE.arenaLeft,
  arenaRight: NIGHT_ONE.arenaRight,
  arenaGateX: NIGHT_ONE.arenaGateX,
  bossX: NIGHT_ONE.bossX,
  exitX: NIGHT_ONE.stoneGateX,
  ground: GROUND_SEGMENTS,
  ledges: LEDGES,
  veiled: VEILED_PLATFORMS,
  thorns: THORN_ROWS,
  quicksand: [],
  blocks: [],
  pools: [],
  hooks: [],
  lamps: LAMP_STANDS,
  hints: TUTORIAL_HINTS,
  enemies: ENEMY_SPAWNS.map((item) => ({ ...item, look: DOLL_LOOK })),
  moths: MOTH_SPAWNS,
  boss: {
    def: STONE_GATE_BOSS,
    look: { texture: 'stone-gate-sentinel-model', height: 360, tint: 0x8a9190 },
    lines: BOSS_LINES,
  },
  reward: 'mistStep',
  chapterId: 'stone-gate-breath',
};

const NIGHT_2: NightDefinition = {
  index: 1, id: 'quicksand-road', ordinal: '第二夜', area: '流沙古道', storyteller: '駝鈴商隊', story: '沒有終點的商路',
  palette: {
    sky: 0x1a140e, farTint: 0xe3b98a, midTint: 0xcf9f6c, fogTint: 0xe8c48e,
    ground: 0x2a1f15, groundTop: 0x4b3622, groundLine: 0xc69a5e, grass: 0x8c6a3f,
    ledge: 0x3a2c1c, ledgeLine: 0xd8b070, attack: 0xd9b26a, darkness: 0.5,
  },
  ...arena(6_000),
  ground: [{ from: 0, to: 1_900 }, { from: 2_280, to: 4_000 }, { from: 4_240, to: 6_000 }],
  ledges: [{ x: 2_700, y: 470, width: 180 }, { x: 3_300, y: 470, width: 160 }],
  veiled: [],
  thorns: [{ x: 3_700, width: 100 }],
  quicksand: [{ from: 1_200, to: 1_650, deep: false }, { from: 2_900, to: 3_250, deep: false }],
  blocks: [],
  pools: [],
  hooks: [],
  lamps: [
    lamp('caravan-lamp', 2_500, '駝鈴商隊的營火', [
      '商隊的老嚮導：「白貓，這條路我們走了一千夜，還是沒走到盡頭。」',
      '老嚮導：「鈴駝之主說，商路不能有終點，有終點的故事就會被忘記。」',
      '老嚮導：「流沙會拖住腳。等你打贏祂，沙就認得你了。」',
    ]),
    lamp('dune-lamp', 4_480, '沙丘上的燈臺', ['燈座上的字：「駱駝的鈴響三聲，就是祂要衝過來了。」']),
  ],
  hints: [
    hint(1_150, '流沙會拖慢腳步，跳躍也變低'),
    hint(1_780, '霧行　・　在空中按 Shift，閃避跨過大缺口', '霧行　・　在空中按 LB，閃避跨過大缺口'),
    hint(4_600, '鈴駝之主的衝撞貼著地面　・　跳起來就能躲過'),
  ],
  enemies: [
    spawn(SAND_DOLL, DOLL_LOOK, 900),
    spawn(BELL_THIEF, { ...GOBLIN_LOOK, tint: 0xd8b98e }, 3_050),
    spawn(BELL_THIEF, { ...GOBLIN_LOOK, tint: 0xd8b98e }, 3_850, 140),
    spawn(archetype(SHELLED_STRAW_DOLL, { id: 'sand-shell-doll', name: '沙殼草偶' }), { ...DOLL_LOOK, tint: 0xc0a580 }, 4_300, 120, 1.2),
  ],
  moths: [{ x: 3_400, y: 360 }, { x: 4_100, y: 330 }],
  boss: {
    def: BELL_CAMEL_LORD,
    look: { texture: 'ancient-guardian-model', height: 340, tint: 0xd8b07c },
    lines: {
      intro: ['鈴駝之主：「又一個想走到盡頭的旅人。」', '鈴駝之主：「商路不能結束。結束了，誰還記得我們？」'],
      phaseTwo: '鈴駝之主的鈴鐺結出夜殼　・　舉燈照它',
      phaseThree: '鈴駝之主：「鈴聲……越來越遠了……」',
      ending: [
        '最後一聲駝鈴落進沙裡，商路的盡頭亮起一盞燈。',
        '說書人的字：「第二夜，白貓走到了商路的盡頭。原來盡頭不是結束，是到了。」',
        '獲得能力　《沙行》',
      ],
    },
  },
  reward: 'sandWalk',
  chapterId: null,
};

const NIGHT_3: NightDefinition = {
  index: 2, id: 'sunken-gate', ordinal: '第三夜', area: '沉沙門', storyteller: '斷弦說書人哈希姆', story: '影偶戲',
  palette: {
    sky: 0x130f17, farTint: 0xb59aa8, midTint: 0x9d8494, fogTint: 0xc9a7b8,
    ground: 0x1d161d, groundTop: 0x3a2a34, groundLine: 0xb08aa0, grass: 0x6e5466,
    ledge: 0x30242c, ledgeLine: 0xc9a0b4, attack: 0xb98ad0, darkness: 0.62,
  },
  ...arena(6_200),
  ground: [{ from: 0, to: 2_600 }, { from: 2_980, to: 3_500 }, { from: 4_100, to: 6_200 }],
  ledges: [{ x: 2_200, y: 470, width: 160 }, { x: 4_400, y: 470, width: 180 }],
  veiled: [{ x: 3_570, y: 530, width: 130 }, { x: 3_760, y: 480, width: 130 }, { x: 3_950, y: 520, width: 130 }],
  thorns: [{ x: 1_100, width: 100 }, { x: 4_650, width: 90 }],
  quicksand: [{ from: 1_400, to: 1_900, deep: true }],
  blocks: [],
  pools: [],
  hooks: [],
  lamps: [
    lamp('gate-lamp-3', 2_350, '沉沙門下的燈臺', [
      '牆上的影子在演一齣戲，演到一半就停了。',
      '影子：「哈希姆的琴弦斷了，故事就卡在這裡。」',
    ]),
    lamp('stage-lamp', 4_500, '影偶戲台邊的燈', ['戲台的布幕寫著：「影子會先動，人才會動。看影子。」']),
  ],
  hints: [
    hint(1_300, '深流沙會把你吞下去　・　沙行讓你走得過去'),
    hint(3_420, '按住 V 舉燈　・　照出沙文平台', '按住 RT 舉燈　・　照出沙文平台'),
  ],
  enemies: [
    spawn(SHADOW_PUPPET, { ...GOBLIN_LOOK, tint: 0x8c7a96 }, 800),
    spawn(SHADOW_PUPPET, { ...GOBLIN_LOOK, tint: 0x8c7a96 }, 2_200, 160),
    spawn(SHADOW_PUPPET, { ...GOBLIN_LOOK, tint: 0x8c7a96 }, 3_250, 140),
    spawn(archetype(SHELLED_STRAW_DOLL, { id: 'veil-puppet', name: '夜幕影偶', maxHealth: 80 }), { ...DOLL_LOOK, tint: 0x9a86a8 }, 4_700, 140, 1.25),
  ],
  moths: [{ x: 3_700, y: 330 }, { x: 4_300, y: 340 }],
  boss: {
    def: HASHIM,
    look: { texture: 'forest-goblin-model', height: 330, tint: 0xa58fb4 },
    lines: {
      intro: ['哈希姆：「你看見了嗎？這齣戲沒有結局。」', '哈希姆：「弦斷的那一夜，我就決定讓所有人留在這裡看下去。」'],
      phaseTwo: '哈希姆的影偶披上夜殼　・　舉燈照它',
      phaseThree: '哈希姆：「別……別讓戲演完……」',
      ending: [
        '斷掉的琴弦被燈光接了起來，影偶戲終於演到最後一幕。',
        '說書人的字：「第三夜，白貓替哈希姆把戲看完了。」',
        '獲得能力　《影偶》',
      ],
    },
  },
  reward: 'puppetThrust',
  chapterId: null,
};

const NIGHT_4: NightDefinition = {
  index: 3, id: 'mirror-market', ordinal: '第四夜', area: '鏡市', storyteller: '千面商人瑪菈', story: '換臉的人',
  palette: {
    sky: 0x0e1418, farTint: 0x9fc4cf, midTint: 0x8cb2bd, fogTint: 0xb8dce4,
    ground: 0x141c20, groundTop: 0x2a3b42, groundLine: 0x8fc0cc, grass: 0x5e8692,
    ledge: 0x243138, ledgeLine: 0xa6d2dc, attack: 0xbfe6f0, darkness: 0.55,
  },
  ...arena(6_200),
  ground: [{ from: 0, to: 3_700 }, { from: 4_080, to: 6_200 }],
  ledges: [{ x: 1_100, y: 470, width: 160 }, { x: 2_900, y: 470, width: 160 }],
  veiled: [],
  thorns: [{ x: 3_000, width: 90 }],
  quicksand: [{ from: 2_150, to: 2_600, deep: true }],
  blocks: [
    { x: 1_600, width: 60, height: 420, breakable: true },
    { x: 3_350, width: 60, height: 420, breakable: true },
  ],
  pools: [],
  hooks: [],
  lamps: [
    lamp('mask-lamp', 1_950, '面具攤的燈', [
      '面具攤沒有老闆，只有一面鏡子。',
      '鏡子裡的貓開口：「你也想換一張臉嗎？瑪菈什麼臉都賣。」',
      '鏡子：「裂開的牆後面還有攤子。用影偶撞過去。」',
    ]),
    lamp('mirror-lamp', 4_400, '鏡廊盡頭的燈臺', ['燈座上的字：「她換了一千張臉，最後忘了自己原本長什麼樣。」']),
  ],
  hints: [
    hint(1_450, '有裂痕的牆　・　影偶：閃避撞上去就會碎'),
    hint(3_550, '大缺口　・　霧行在空中再閃一次'),
  ],
  enemies: [
    spawn(MASK_SELLER, { ...DOLL_LOOK, tint: 0xa8c8d0 }, 1_000, 200),
    spawn(BELL_THIEF, { ...GOBLIN_LOOK, tint: 0x9dbdc6 }, 2_800, 200),
    spawn(MASK_SELLER, { ...DOLL_LOOK, tint: 0xa8c8d0 }, 4_700, 200, 1.2),
  ],
  moths: [{ x: 2_400, y: 330 }, { x: 4_200, y: 320 }],
  boss: {
    def: MARA,
    look: { texture: 'traveler-model', height: 330, tint: 0xa9d4de },
    lines: {
      intro: ['瑪菈：「哎呀，一張乾淨的臉。賣給我吧？」', '瑪菈：「不賣？那我就自己拿。」'],
      phaseTwo: '瑪菈的面具結出夜殼　・　舉燈照它',
      phaseThree: '瑪菈：「這張臉……是誰的……」',
      ending: [
        '一千張面具落地，最後剩下一張素白的臉。',
        '說書人的字：「第四夜，瑪菈想起自己的臉。她把一只紙鳶送給白貓。」',
        '獲得能力　《紙鳶》',
      ],
    },
  },
  reward: 'paperKite',
  chapterId: null,
};

const NIGHT_5: NightDefinition = {
  index: 4, id: 'star-well', ordinal: '第五夜', area: '星井', storyteller: '井底的歌者奈拉', story: '井底的歌',
  palette: {
    sky: 0x0a0d1c, farTint: 0x8f9adf, midTint: 0x7f88c9, fogTint: 0xb0b8ff,
    ground: 0x12142a, groundTop: 0x262b52, groundLine: 0x9aa6f0, grass: 0x5a63a8,
    ledge: 0x22264a, ledgeLine: 0xb4bcff, attack: 0xdfe4ff, darkness: 0.64,
  },
  ...arena(6_400),
  ground: [{ from: 0, to: 2_400 }, { from: 2_900, to: 6_400 }],
  ledges: [{ x: 1_000, y: 380, width: 160 }, { x: 3_300, y: 470, width: 180 }],
  veiled: [],
  thorns: [{ x: 1_700, width: 100 }, { x: 4_300, width: 100 }],
  quicksand: [],
  blocks: [
    { x: 1_300, width: 140, height: 220, breakable: false },
    { x: 3_700, width: 60, height: 420, breakable: true },
  ],
  pools: [],
  hooks: [],
  lamps: [
    lamp('well-lamp', 2_150, '星井邊的燈', [
      '井裡傳上來歌聲，一句一句往下沉。',
      '歌聲：「掉進井裡的星星，都在等人把歌唱完。」',
    ]),
    lamp('star-lamp', 4_650, '井底的燈臺', ['燈座上的字：「她唱的每一顆星，都是沒回家的人。」']),
  ],
  hints: [
    hint(1_150, '紙鳶　・　在空中再按一次跳躍，二段跳', '紙鳶　・　在空中再按一次 A，二段跳'),
    hint(2_250, '這個缺口要用盡：二段跳再加空中閃避'),
  ],
  enemies: [
    spawn(WELL_HOUND, { ...HOUND_LOOK, tint: 0x9aa4e8 }, 700),
    spawn(WELL_HOUND, { ...HOUND_LOOK, tint: 0x9aa4e8 }, 3_200, 200),
    spawn(archetype(SHELLED_STRAW_DOLL, { id: 'star-shell', name: '星殼草偶', maxHealth: 90 }), { ...DOLL_LOOK, tint: 0x9ea6e0 }, 4_100, 160, 1.25),
    spawn(WELL_HOUND, { ...HOUND_LOOK, tint: 0x9aa4e8 }, 4_800, 160),
  ],
  moths: [{ x: 2_100, y: 300 }, { x: 3_500, y: 320 }, { x: 4_500, y: 300 }],
  boss: {
    def: NAILA,
    look: { texture: 'traveler-model', height: 340, tint: 0x9fa9f0 },
    lines: {
      intro: ['奈拉：「噓。你聽，這首歌還沒唱完。」', '奈拉：「留下來陪我唱吧，唱到星星全部沉下去。」'],
      phaseTwo: '奈拉的歌聲結出夜殼　・　舉燈照它',
      phaseThree: '奈拉：「最後一句……我忘了……」',
      ending: [
        '白貓的燈照進井底，最後一句歌詞浮上水面。',
        '說書人的字：「第五夜，奈拉唱完了歌，井裡的星星一顆顆回到天上。」',
        '獲得能力　《星潛》',
      ],
    },
  },
  reward: 'starDive',
  chapterId: null,
};

const NIGHT_6: NightDefinition = {
  index: 5, id: 'ink-tower', ordinal: '第六夜', area: '墨塔書院', storyteller: '老墨師', story: '寫不完的書',
  palette: {
    sky: 0x0d0d0f, farTint: 0x9a9a9a, midTint: 0x7d7d80, fogTint: 0xb8b8bc,
    ground: 0x121214, groundTop: 0x26262a, groundLine: 0xc9c2b0, grass: 0x55555a,
    ledge: 0x222226, ledgeLine: 0xd6cdb4, attack: 0x9a9aa8, darkness: 0.6,
  },
  ...arena(6_400),
  ground: [{ from: 0, to: 1_500 }, { from: 2_140, to: 3_500 }, { from: 4_100, to: 6_400 }],
  ledges: [{ x: 1_000, y: 470, width: 160 }, { x: 4_700, y: 470, width: 180 }],
  veiled: [{ x: 3_570, y: 530, width: 130 }, { x: 3_760, y: 480, width: 130 }, { x: 3_950, y: 520, width: 130 }],
  thorns: [{ x: 2_400, width: 100 }],
  quicksand: [],
  blocks: [
    { x: 2_800, width: 160, height: 230, breakable: false },
    { x: 4_420, width: 60, height: 420, breakable: true },
  ],
  pools: [{ from: 1_500, to: 2_140, depth: 160 }],
  hooks: [],
  lamps: [
    lamp('scribe-lamp', 1_300, '書院門口的燈', [
      '書院裡的書都只寫到一半。',
      '書僮：「老墨師說，書寫完了，故事裡的人就要走了。」',
      '書僮：「墨池很深。會潛水的話，可以從底下游過去。」',
    ]),
    lamp('library-lamp', 4_600, '藏書樓的燈臺', ['燈座上的字：「他寫了一千年，只是捨不得寫最後一個字。」']),
  ],
  hints: [
    hint(1_420, '星潛　・　跳進墨池，按跳躍往上游', '星潛　・　跳進墨池，按 A 往上游'),
    hint(2_700, '高台　・　二段跳上去'),
  ],
  enemies: [
    spawn(INK_SCRIBE, { ...DOLL_LOOK, tint: 0x8a8a90 }, 800, 200),
    spawn(WELL_HOUND, { ...HOUND_LOOK, tint: 0x6a6a70 }, 2_400, 160),
    spawn(INK_SCRIBE, { ...DOLL_LOOK, tint: 0x8a8a90 }, 3_200, 160, 1.15),
    spawn(INK_SCRIBE, { ...DOLL_LOOK, tint: 0x8a8a90 }, 4_850, 200, 1.25),
  ],
  moths: [{ x: 3_700, y: 330 }, { x: 4_300, y: 300 }],
  boss: {
    def: OLD_INK_MASTER,
    look: { texture: 'ancient-guardian-model', height: 360, tint: 0x8c8c94 },
    lines: {
      intro: ['老墨師：「別往下讀了，孩子。」', '老墨師：「最後一頁一翻過去，大家就都散了。」'],
      phaseTwo: '老墨師的書頁結出夜殼　・　舉燈照它',
      phaseThree: '老墨師：「我的手……握不住筆了……」',
      ending: [
        '白貓用燈替老墨師照亮最後一行，他寫下了最後一個字。',
        '說書人的字：「第六夜，書寫完了。書裡的人沒有走，他們留在讀過的人心裡。」',
        '獲得能力　《墨線》',
      ],
    },
  },
  reward: 'inkLine',
  chapterId: null,
};

const NIGHT_7: NightDefinition = {
  index: 6, id: 'sleepless-palace', ordinal: '第七夜', area: '未眠宮', storyteller: '未眠之王', story: '王的誓言',
  palette: {
    sky: 0x120b08, farTint: 0xd69a6a, midTint: 0xb98058, fogTint: 0xf0b884,
    ground: 0x1e130d, groundTop: 0x3e2618, groundLine: 0xe0a060, grass: 0x8a5a36,
    ledge: 0x33201a, ledgeLine: 0xeab070, attack: 0xffb468, darkness: 0.66,
  },
  ...arena(6_800),
  ground: [{ from: 0, to: 1_600 }, { from: 2_400, to: 2_900 }, { from: 3_540, to: 6_800 }],
  ledges: [{ x: 1_100, y: 470, width: 160 }, { x: 5_000, y: 470, width: 160 }],
  veiled: [],
  thorns: [{ x: 1_300, width: 100 }, { x: 5_200, width: 90 }],
  quicksand: [{ from: 4_600, to: 4_950, deep: true }],
  blocks: [
    { x: 3_900, width: 150, height: 230, breakable: false },
    { x: 4_350, width: 60, height: 420, breakable: true },
  ],
  pools: [{ from: 2_900, to: 3_540, depth: 160 }],
  hooks: [{ x: 1_820, y: 380 }, { x: 2_160, y: 360 }],
  lamps: [
    lamp('outer-court-lamp', 2_650, '外廷的燈', [
      '宮裡的人都醒著，眼睛睜得大大的，卻一動也不動。',
      '墨鴉：「王發誓，只要故事不結束，沙城就不會毀滅。」',
      '墨鴉：「所以千夜一直停在第一千夜。去把故事說完吧，白貓。」',
    ]),
    lamp('throne-lamp', 5_300, '王座前的燈臺', ['燈座上的字：「說書人留給你最後一盞燈。」']),
  ],
  hints: [
    hint(1_500, '墨線　・　空中靠近墨鉤時按 E，把自己拉過去', '墨線　・　空中靠近墨鉤時按十字鍵上，把自己拉過去'),
  ],
  enemies: [
    spawn(SLEEPLESS_GUARD, { ...GOBLIN_LOOK, tint: 0xc8906a }, 800, 220),
    spawn(SLEEPLESS_GUARD, { ...GOBLIN_LOOK, tint: 0xc8906a }, 2_650, 180),
    spawn(WELL_HOUND, { ...HOUND_LOOK, tint: 0xb87c58 }, 3_700, 120),
    spawn(SLEEPLESS_GUARD, { ...GOBLIN_LOOK, tint: 0xc8906a }, 5_100, 160, 1.2),
  ],
  moths: [{ x: 2_700, y: 300 }, { x: 4_200, y: 300 }, { x: 5_200, y: 320 }],
  boss: {
    def: SLEEPLESS_KING,
    look: { texture: 'stone-gate-sentinel-model', height: 400, tint: 0xd39a6a },
    lines: {
      intro: ['未眠之王：「你從霧林一路走到這裡，聽完了六個故事。」', '未眠之王：「那你該懂了。故事一結束，沙城就會消失。」'],
      phaseTwo: '未眠之王的王冠結出夜殼　・　舉燈照它',
      phaseThree: '未眠之王：「我只是……不想讓大家散去……」',
      ending: [
        '王闔上眼睛，一千夜以來第一次睡著了。',
        '沙城沒有消失。天亮了，街上的人伸著懶腰，像是做了一個很長的夢。',
        '說書人的字：「第一千零一夜，白貓把故事說完了。」',
      ],
    },
  },
  reward: null,
  chapterId: null,
};

export const NIGHTS: readonly NightDefinition[] = [NIGHT_1, NIGHT_2, NIGHT_3, NIGHT_4, NIGHT_5, NIGHT_6, NIGHT_7];

export function nightAt(index: number): NightDefinition {
  return NIGHTS[Math.max(0, Math.min(NIGHTS.length - 1, Math.floor(index)))];
}

/** 這一夜開始時主角已經有的能力：前面每一夜的獎勵 */
export function abilitiesBefore(index: number): AbilityId[] {
  return NIGHTS.slice(0, index).map((night) => night.reward).filter((id): id is AbilityId => id !== null);
}
