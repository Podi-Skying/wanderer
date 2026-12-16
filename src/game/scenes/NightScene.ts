import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { ACTION_RULES, canJumpFromGroundGrace, COMBAT_FEEL, cutJumpVelocity, hasBufferedJump } from '../data/actionTuning';
import { MOTH, THORN_CYCLE, thornsOut, veiledPlatformSolid, type LampStandDefinition } from '../data/nightOneLevel';
import { abilitiesBefore, nightAt, NIGHTS, type NightDefinition, type NightEnemySpawn } from '../data/nights';
import { lanternLightRadius } from '../systems/actionCombat';
import {
  clearAdventureCheckpoint, collectStarSand, createAdventureRun, loadAdventureProfile, saveAdventureCheckpoint,
  saveAdventureProfile, STONE_GATE_CHAPTER_ID, unlockQSkill, type AdventureProfile, type AdventureRun,
} from '../systems/adventure';
import {
  createEnemyBrain, damageEnemyBrain, exposeShell, stepEnemy, stepMoth, type EnemyBrain, type MothState,
} from '../systems/enemyBrain';
import {
  advanceCombo, cancelCombo, comboDamageFor, createComboState, isFinisher, markHitResolved, pressAttack, type ComboState,
} from '../systems/meleeCombo';
import {
  awakenNightBoss, bossWindupMs, chargeHits, createBoss, damageNightBoss, exposeNightBossShell, groundSlamHits, stepNightBoss,
  volleyTargets, type BossAttack, type BossDefinition, type BossEvent, type BossState,
} from '../systems/bossBrain';
import {
  ABILITIES, completeNight, grantAbility, hasAbility, nightIndexOf, type AbilityId,
} from '../systems/journey';
import {
  canAirDash, inkLineLaunch, maxJumps, nearestInkHook, puppetBreaksWall, QUICKSAND_SINK_LIMIT_PX, quicksandAt,
  quicksandEffect, type InkHook,
} from '../systems/traversal';
import { STONE_GATE_BOSS } from '../systems/stoneGateBoss';
import {
  buyUpgrade, chapterDamageFor, maxHealthFor, maxLanternEnergyFor, nextUpgradeCost, UPGRADE_ORDER, UPGRADES, upgradeLevel,
} from '../systems/upgrades';
import { loadSfxMuted, playSfx, saveSfxMuted, type SfxId } from '../systems/sfx';
import { ambienceFor, startAmbience, type AmbienceHandle } from '../systems/ambience';
import { CatRigView, catRigGhost } from '../objects/CatRigView';
import type { CatClip } from '../systems/catRig';
import {
  carrySand, dropSandOnDeath, LOST_SAND_PICKUP_PX, lostSandHere, recoverLostSand, settleSand,
} from '../systems/lostSand';
import { addText, COLORS, SERIF } from '../ui/draw';

/**
 * 七夜共用的橫向關卡場景。關卡內容全部來自 data/nights.ts：
 * 進場時依存檔的 nightIndex 讀出那一夜，蓋地形、燈臺、敵人與頭目。
 * 第一夜就是垂直切片（霧林邊境 → 石門守像）；第七夜打完旅程結束。
 */

const G = 600;
const HERO_SCALE = 0.22;
const DASH_SPEED = COMBAT_FEEL.dashDistancePx / (COMBAT_FEEL.dashDurationMs / 1_000);
const BASE_HEALTH = ACTION_RULES.maxPlayerHealth;
const BASE_ENERGY = ACTION_RULES.maxLanternEnergy;

type KeyName = 'A' | 'D' | 'LEFT' | 'RIGHT' | 'SPACE' | 'W' | 'UP' | 'X' | 'J' | 'C' | 'K' | 'V' | 'L' | 'SHIFT' | 'Q' | 'E';
type KeyMap = Record<KeyName, Phaser.Input.Keyboard.Key>;
type PadButtons = { jump: boolean; dash: boolean; melee: boolean; starfire: boolean; skill: boolean; interact: boolean; pause: boolean; raise: boolean };

interface EnemyActor {
  spawn: NightEnemySpawn;
  brain: EnemyBrain;
  sprite: Phaser.GameObjects.Image;
  shell: Phaser.GameObjects.Graphics;
  glint: Phaser.GameObjects.Image;
  x: number;
  baseScale: number;
  pushVelocity: number;
}

interface MothActor {
  state: MothState;
  view: Phaser.GameObjects.Container;
  alive: boolean;
  nextHurtAt: number;
}

interface Pickup {
  kind: 'shard' | 'sand';
  view: Phaser.GameObjects.Image;
  x: number;
  y: number;
  vy: number;
  bornAt: number;
}

interface Rock {
  x: number;
  shadow: Phaser.GameObjects.Ellipse;
  stone: Phaser.GameObjects.Image | null;
}

interface MistWave {
  left: number;
  right: number;
  hitDone: boolean;
  view: Phaser.GameObjects.Graphics;
  damage: number;
}

export class NightScene extends Phaser.Scene {
  private run!: AdventureRun;
  private profile!: AdventureProfile;
  private keys!: KeyMap;
  private player!: Phaser.Physics.Arcade.Sprite;
  private ground!: Phaser.Physics.Arcade.StaticGroup;
  private ledges!: Phaser.Physics.Arcade.StaticGroup;
  private veiled!: Phaser.Physics.Arcade.StaticGroup;
  private veiledViews: Phaser.GameObjects.Graphics[] = [];
  private farLayer!: Phaser.GameObjects.TileSprite;
  private midLayer!: Phaser.GameObjects.TileSprite;
  private fgLayer!: Phaser.GameObjects.TileSprite;
  private fogLayers: Phaser.GameObjects.TileSprite[] = [];
  private darkness!: Phaser.GameObjects.RenderTexture;
  private lightBrush!: Phaser.GameObjects.Image;
  private lanternGlow!: Phaser.GameObjects.Image;
  private thornViews: Phaser.GameObjects.Graphics[] = [];
  private slash!: Phaser.GameObjects.Graphics;

  private health: number = BASE_HEALTH;
  private energy: number = BASE_ENERGY;
  private facing = 1;
  private jumpCount = 0;
  private lastGroundedAt = 0;
  private jumpBufferedAt = Number.NEGATIVE_INFINITY;
  private airDashUsed = false;
  private dashUntil = 0;
  private dashDirection = 1;
  private nextDashAt = 0;
  private invulnerableUntil = 0;
  private hurtUntil = 0;
  private hitStopUntil = 0;
  private poseUntil = 0;
  private poseFrame = 0;
  private poseClip: CatClip = 'attack1';
  private catRig: CatRigView | null = null;
  private nextStarfireAt = 0;
  private nextSkillAt = 0;
  private lastSafeX = 160;
  private lostSandView: Phaser.GameObjects.Container | null = null;
  private muted = loadSfxMuted();
  private ambience: AmbienceHandle | null = null;
  private ambienceTense = false;
  private lampMenu: Phaser.GameObjects.Container | null = null;
  private lampMenuText!: Phaser.GameObjects.Text;
  private lampMenuIndex = 0;
  /** 暫停與燈臺選單累積的時間；遊戲邏輯的時間扣掉它，暫停時敵人與頭目的計時不會偷跑 */
  private pausedTotal = 0;
  private pausedAt = 0;
  private soundText!: Phaser.GameObjects.Text;
  private raised = false;
  private lastRaisedAt = Number.NEGATIVE_INFINITY;
  private combo: ComboState = createComboState();
  private reducedMotion = false;
  private paused = false;
  private resolved = false;
  private usingPad = false;
  private previousPad: PadButtons = { jump: false, dash: false, melee: false, starfire: false, skill: false, interact: false, pause: false, raise: false };

  private enemies: EnemyActor[] = [];
  private moths: MothActor[] = [];
  private pickups: Pickup[] = [];
  private starfires: { view: Phaser.GameObjects.Image; vx: number; bornAt: number }[] = [];
  private lampViews = new Map<string, Phaser.GameObjects.Image>();
  private litLamps = new Set<string>();
  private lampsSpoken = new Set<string>();
  private hintsShown = new Set<number>();
  private currentLamp: LampStandDefinition | null = null;

  private night: NightDefinition = NIGHTS[0];
  private bossDef: BossDefinition = STONE_GATE_BOSS;
  private bossScale = 360 / 512;
  private bossX = 0;
  private boss: BossState = createBoss(STONE_GATE_BOSS);
  private bossSprite!: Phaser.GameObjects.Image;
  private bossHeart!: Phaser.GameObjects.Graphics;
  private bossCrack!: Phaser.GameObjects.Graphics;
  private bossBar!: Phaser.GameObjects.Graphics;
  private bossName!: Phaser.GameObjects.Text;
  private arenaWall!: Phaser.GameObjects.Graphics;
  private arenaLocked = false;
  private rocks: Rock[] = [];
  private mistWave: MistWave | null = null;
  private telegraphAttack: BossAttack | null = null;
  private telegraphEndsAt = 0;
  private telegraphStartedAt = 0;
  private stoneGateGlow!: Phaser.GameObjects.Image;
  private charge: { from: number; to: number; startedAt: number; durationMs: number; damage: number; hitDone: boolean } | null = null;
  private chargeTarget = 0;
  private volleyMarks: { x: number; view: Phaser.GameObjects.Ellipse }[] = [];

  private blocks!: Phaser.Physics.Arcade.StaticGroup;
  private brokenBlocks = new Set<number>();
  private blockViews: Phaser.GameObjects.Graphics[] = [];
  private poolFloors!: Phaser.Physics.Arcade.StaticGroup;
  private terrainFx!: Phaser.GameObjects.Graphics;
  private sinkDepth = 0;
  private swimming = false;
  private zipHook: InkHook | null = null;
  private zipUntil = 0;
  private inkLine!: Phaser.GameObjects.Graphics;

  private hud!: Phaser.GameObjects.Graphics;
  private sandText!: Phaser.GameObjects.Text;
  private messageText!: Phaser.GameObjects.Text;
  private hintText!: Phaser.GameObjects.Text;
  private promptText!: Phaser.GameObjects.Text;
  private pausePanel!: Phaser.GameObjects.Container;

  constructor() {
    super('NightScene');
  }

  create() {
    this.run = (this.registry.get('adventureRun') as AdventureRun | undefined) ?? createAdventureRun();
    this.profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined) ?? loadAdventureProfile();
    this.night = nightAt(nightIndexOf(this.run));
    // 舊存檔或直接跳關時，補上前面幾夜應有的能力
    abilitiesBefore(this.night.index).forEach((id) => { this.run = grantAbility(this.run, id); });
    this.run = { ...this.run, nightIndex: this.night.index };
    this.registry.set('adventureRun', this.run);
    this.bossDef = this.night.boss.def;
    this.bossX = this.night.bossX;
    this.resetFields();
    this.health = Phaser.Math.Clamp(this.run.playerHealth || this.maxHealth, 1, this.maxHealth);
    this.energy = Phaser.Math.Clamp(this.run.checkpoint?.lanternEnergy ?? this.maxEnergy, 0, this.maxEnergy);
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    this.physics.world.setBounds(0, 0, this.night.width, GAME_HEIGHT + 400);
    const bossSource = this.textures.exists(this.night.boss.look.texture)
      ? this.textures.get(this.night.boss.look.texture).getSourceImage().height : 512;
    this.bossScale = this.night.boss.look.height / (bossSource || 512);

    this.createTextures();
    this.createBackground();
    this.createLevel();
    this.createLampStands();
    this.createLostSand();
    this.createEnemies();
    this.createBoss();
    this.createPlayer();
    this.createDarkness();
    this.createHud();
    this.createPausePanel();
    this.bindInput();
    this.startNightAmbience();
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => this.stopNightAmbience());

    const spawnLamp = this.spawnLamp();
    if (spawnLamp) {
      this.player.setPosition(spawnLamp.x + 40, G);
      this.lastSafeX = spawnLamp.x + 40;
      this.currentLamp = spawnLamp;
      this.litLamps.add(spawnLamp.id);
      this.lampsSpoken.add(spawnLamp.id);
      this.night.lamps.filter((stand) => stand.x <= spawnLamp.x).forEach((stand) => {
        this.litLamps.add(stand.id);
        this.lampsSpoken.add(stand.id);
      });
      this.refreshLampViews();
      this.hintsShown = new Set(this.night.hints.map((_, index) => index).filter((index) => this.night.hints[index].x < spawnLamp.x));
    }

    this.cameras.main.setBounds(0, 0, this.night.width, GAME_HEIGHT);
    this.cameras.main.startFollow(this.player, true, 0.09, 0.08);
    this.cameras.main.setFollowOffset(-120, 40);
    this.cameras.main.fadeIn(500, 5, 8, 12);
    if (spawnLamp) {
      this.showMessage(`${spawnLamp.name}　・　燈火帶你回來了`, 2_600);
    } else {
      this.speak([
        `${this.night.ordinal}　${this.night.area}`,
        `${this.night.storyteller}〈${this.night.story}〉`,
      ], 2_000);
    }
  }

  private resetFields() {
    this.lampMenu = null;
    this.lampMenuIndex = 0;
    this.pausedTotal = 0;
    this.pausedAt = 0;
    // 從暫停選單回主選單時，時鐘與物理可能還停著
    this.time.paused = false;
    if (this.physics.world?.isPaused) this.physics.world.resume();
    this.lostSandView = null;
    this.veiledViews = [];
    this.fogLayers = [];
    this.thornViews = [];
    this.enemies = [];
    this.moths = [];
    this.pickups = [];
    this.starfires = [];
    this.lampViews = new Map();
    this.litLamps = new Set();
    this.lampsSpoken = new Set();
    this.hintsShown = new Set();
    this.currentLamp = null;
    this.rocks = [];
    this.mistWave = null;
    this.telegraphAttack = null;
    this.boss = createBoss(this.bossDef);
    this.charge = null;
    this.volleyMarks = [];
    this.brokenBlocks = new Set();
    this.blockViews = [];
    this.sinkDepth = 0;
    this.swimming = false;
    this.zipHook = null;
    this.zipUntil = 0;
    this.arenaLocked = false;
    this.combo = createComboState();
    this.facing = 1;
    this.jumpCount = 0;
    this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
    this.airDashUsed = false;
    this.dashUntil = 0;
    this.nextDashAt = 0;
    this.invulnerableUntil = 0;
    this.hurtUntil = 0;
    this.hitStopUntil = 0;
    this.poseUntil = 0;
    this.nextStarfireAt = 0;
    this.nextSkillAt = 0;
    this.lastSafeX = this.night.heroStartX;
    this.raised = false;
    this.lastRaisedAt = Number.NEGATIVE_INFINITY;
    this.paused = false;
    this.resolved = false;
  }

  /** 從存檔的燈臺位置決定出生點；第 1 夜頭目關直接從石門前燈臺開始 */
  private spawnLamp(): LampStandDefinition | null {
    const checkpointX = this.run.checkpoint?.x;
    const saved = this.night.lamps.find((stand) => stand.x === checkpointX);
    if (saved) return saved;
    // 舊存檔：第一夜的 stageIndex 1 代表已經打到石門守像前
    if (this.night.index === 0 && this.run.stageIndex === 1) return this.night.lamps[this.night.lamps.length - 1];
    return null;
  }

  // ───────────────────────── 素材與場景 ─────────────────────────

  private createTextures() {
    const radial = (key: string, size: number, stops: [number, string][]) => {
      if (this.textures.exists(key)) return;
      const texture = this.textures.createCanvas(key, size, size);
      if (!texture) return;
      const context = texture.getContext();
      const gradient = context.createRadialGradient(size / 2, size / 2, 0, size / 2, size / 2, size / 2);
      stops.forEach(([offset, color]) => gradient.addColorStop(offset, color));
      context.fillStyle = gradient;
      context.fillRect(0, 0, size, size);
      texture.refresh();
    };
    radial('n1-glow', 256, [[0, 'rgba(255,214,140,0.85)'], [0.35, 'rgba(241,170,90,0.32)'], [1, 'rgba(241,170,90,0)']]);
    radial('n1-light-mask', 256, [[0, 'rgba(255,255,255,1)'], [0.55, 'rgba(255,255,255,0.85)'], [1, 'rgba(255,255,255,0)']]);
    radial('n1-dot', 16, [[0, 'rgba(255,236,190,1)'], [1, 'rgba(255,236,190,0)']]);
    radial('n1-mist', 128, [[0, 'rgba(190,214,210,0.55)'], [1, 'rgba(190,214,210,0)']]);

    if (!this.textures.exists('n1-shard')) {
      const g = this.make.graphics({}, false);
      g.fillStyle(0xffd88a, 1);
      g.fillPoints([{ x: 8, y: 0 }, { x: 14, y: 9 }, { x: 8, y: 20 }, { x: 2, y: 9 }], true);
      g.lineStyle(1, 0xfff4d6, 0.9);
      g.strokePoints([{ x: 8, y: 0 }, { x: 14, y: 9 }, { x: 8, y: 20 }, { x: 2, y: 9 }], true);
      g.generateTexture('n1-shard', 16, 20);
      g.destroy();
    }
    if (!this.textures.exists('n1-sand')) {
      const g = this.make.graphics({}, false);
      g.fillStyle(COLORS.energy, 1);
      g.fillPoints([
        { x: 8, y: 0 }, { x: 10, y: 6 }, { x: 16, y: 8 }, { x: 10, y: 10 },
        { x: 8, y: 16 }, { x: 6, y: 10 }, { x: 0, y: 8 }, { x: 6, y: 6 },
      ], true);
      g.generateTexture('n1-sand', 16, 16);
      g.destroy();
    }
    if (!this.textures.exists('n1-rock')) {
      const g = this.make.graphics({}, false);
      g.fillStyle(0x5f6663, 1);
      g.fillPoints([{ x: 10, y: 4 }, { x: 40, y: 0 }, { x: 56, y: 18 }, { x: 50, y: 44 }, { x: 18, y: 50 }, { x: 2, y: 30 }], true);
      g.fillStyle(0x8d918a, 1);
      g.fillPoints([{ x: 12, y: 8 }, { x: 38, y: 4 }, { x: 46, y: 16 }, { x: 20, y: 22 }], true);
      g.generateTexture('n1-rock', 58, 52);
      g.destroy();
    }
    if (!this.textures.exists('n1-lamp')) {
      const g = this.make.graphics({}, false);
      g.fillStyle(0x2b2f33, 1);
      g.fillRect(26, 40, 8, 110);
      g.fillRect(14, 146, 32, 8);
      g.fillStyle(0x3d4245, 1);
      g.fillRoundedRect(14, 10, 32, 36, 6);
      g.lineStyle(2, 0xc6a568, 0.9);
      g.strokeRoundedRect(14, 10, 32, 36, 6);
      g.fillStyle(0xc6a568, 1);
      g.fillTriangle(10, 12, 50, 12, 30, 0);
      g.generateTexture('n1-lamp', 60, 156);
      g.destroy();
    }
    this.mirrorTexture('n1-far', 'mist-far');
    this.mirrorTexture('n1-mid', 'mist-mid');
  }

  /** 把一張背景接上自己的左右翻轉，平鋪時就看不到接縫 */
  private mirrorTexture(target: string, source: string) {
    if (this.textures.exists(target) || !this.textures.exists(source)) return;
    const image = this.textures.get(source).getSourceImage() as HTMLImageElement;
    const texture = this.textures.createCanvas(target, image.width * 2, image.height);
    if (!texture) return;
    const context = texture.getContext();
    context.drawImage(image, 0, 0);
    context.save();
    context.translate(image.width * 2, 0);
    context.scale(-1, 1);
    context.drawImage(image, 0, 0);
    context.restore();
    texture.refresh();
  }

  private createBackground() {
    const palette = this.night.palette;
    this.add.rectangle(0, 0, GAME_WIDTH, GAME_HEIGHT, palette.sky).setOrigin(0).setScrollFactor(0).setDepth(-20);
    const farKey = this.textures.exists('n1-far') ? 'n1-far' : 'mist-far';
    const midKey = this.textures.exists('n1-mid') ? 'n1-mid' : 'mist-mid';
    this.farLayer = this.add.tileSprite(0, 0, GAME_WIDTH, GAME_HEIGHT, farKey).setOrigin(0).setScrollFactor(0).setDepth(-19);
    this.midLayer = this.add.tileSprite(0, 0, GAME_WIDTH, GAME_HEIGHT, midKey).setOrigin(0).setScrollFactor(0).setDepth(-18);
    this.midLayer.setAlpha(0.92);
    this.farLayer.setTint(palette.farTint);
    this.midLayer.setTint(palette.midTint);
    for (let i = 0; i < 2; i += 1) {
      const fog = this.add.tileSprite(0, 330 + i * 150, GAME_WIDTH, 260, 'n1-mist')
        .setOrigin(0).setScrollFactor(0).setDepth(-17 + i * 30).setAlpha(i === 0 ? 0.32 : 0.18)
        .setTileScale(4, 1.2).setTint(palette.fogTint);
      this.fogLayers.push(fog);
    }
    this.fgLayer = this.add.tileSprite(0, 0, GAME_WIDTH, GAME_HEIGHT, 'mist-fg').setOrigin(0).setScrollFactor(0).setDepth(40);
    this.fgLayer.setAlpha(0.82).setTint(palette.midTint);

    // 飄浮的燈塵
    this.add.particles(0, 0, 'n1-dot', {
      x: { min: 0, max: GAME_WIDTH }, y: { min: 80, max: GAME_HEIGHT - 60 },
      lifespan: 6_000, speedX: { min: -8, max: 10 }, speedY: { min: -14, max: -4 },
      scale: { start: 0.5, end: 0 }, alpha: { start: 0.7, end: 0 }, frequency: 260, blendMode: 'ADD',
    }).setScrollFactor(0).setDepth(39);
  }

  private createLevel() {
    const palette = this.night.palette;
    this.ground = this.physics.add.staticGroup();
    this.ledges = this.physics.add.staticGroup();
    this.veiled = this.physics.add.staticGroup();
    this.blocks = this.physics.add.staticGroup();
    this.poolFloors = this.physics.add.staticGroup();
    const art = this.add.graphics().setDepth(5);

    this.night.ground.forEach(({ from, to }) => {
      const width = to - from;
      const block = this.add.rectangle(from, G, width, 160, 0x000000, 0).setOrigin(0);
      this.physics.add.existing(block, true);
      this.ground.add(block);
      art.fillStyle(palette.ground, 1);
      art.fillRect(from, G, width, GAME_HEIGHT - G + 40);
      art.fillStyle(palette.groundTop, 1);
      art.fillRect(from, G, width, 10);
      art.lineStyle(2, palette.groundLine, 0.55);
      art.lineBetween(from, G + 1, to, G + 1);
      for (let x = from + 12; x < to - 8; x += 22) {
        const h = 6 + ((x * 37) % 11);
        art.lineStyle(1.5, palette.grass, 0.65);
        art.lineBetween(x, G + 2, x + 3, G - h);
      }
      art.fillStyle(0x000000, 0.35);
      art.fillRect(from, G + 60, width, GAME_HEIGHT);
    });

    this.night.ledges.forEach(({ x, y, width }) => {
      const block = this.add.rectangle(x, y, width, 18, 0x000000, 0).setOrigin(0);
      this.physics.add.existing(block, true);
      this.ledges.add(block);
      art.fillStyle(palette.ledge, 1);
      art.fillRoundedRect(x, y, width, 18, 5);
      art.lineStyle(2, palette.ledgeLine, 0.6);
      art.lineBetween(x + 6, y + 2, x + width - 6, y + 2);
    });

    this.night.veiled.forEach(({ x, y, width }) => {
      const block = this.add.rectangle(x, y, width, 16, 0x000000, 0).setOrigin(0);
      this.physics.add.existing(block, true);
      this.veiled.add(block);
      const view = this.add.graphics().setDepth(6).setBlendMode(Phaser.BlendModes.ADD);
      view.fillStyle(0xf1c66d, 0.28);
      view.fillRoundedRect(x, y, width, 16, 6);
      view.lineStyle(2, 0xffe2a0, 0.9);
      view.strokeRoundedRect(x, y, width, 16, 6);
      for (let i = 0; i < width - 20; i += 18) {
        view.lineStyle(1.5, 0xfff0c8, 0.8);
        view.lineBetween(x + 10 + i, y + 8, x + 16 + i, y + 5);
      }
      this.veiledViews.push(view);
    });
    if (this.night.veiled.length > 0) {
      // 斷路底下的沙文刻痕：提示這裡有東西
      const xs = this.night.veiled.map((platform) => platform.x + platform.width / 2);
      const center = (Math.min(...xs) + Math.max(...xs)) / 2;
      const hint = this.add.graphics().setDepth(4);
      hint.lineStyle(1, 0xc6a568, 0.25);
      for (let i = 0; i < 6; i += 1) hint.strokeCircle(center, G + 40, 30 + i * 14);
    }

    this.night.thorns.forEach(({ x, width }) => {
      const view = this.add.graphics().setDepth(6);
      view.setData('x', x).setData('width', width);
      this.thornViews.push(view);
    });

    // 流沙：淺的只是拖慢，深的沒有沙行會被吞下去
    this.night.quicksand.forEach(({ from, to, deep }) => {
      art.fillStyle(deep ? 0x8a6a3c : 0xb08a52, 1);
      art.fillRect(from, G - 2, to - from, 14);
      for (let x = from + 10; x < to - 10; x += 26) {
        art.lineStyle(1.5, deep ? 0x5a4426 : 0xd8b878, 0.7);
        art.beginPath();
        art.arc(x, G + 6, 9, Math.PI, Math.PI * 2);
        art.strokePath();
      }
    });

    // 實心方塊：高台與裂牆
    this.night.blocks.forEach((def, index) => {
      const top = G - def.height;
      const block = this.add.rectangle(def.x, top, def.width, def.height, 0x000000, 0).setOrigin(0);
      block.setData('blockIndex', index);
      this.physics.add.existing(block, true);
      this.blocks.add(block);
      const view = this.add.graphics().setDepth(5);
      view.fillStyle(def.breakable ? palette.ledge : palette.ground, 1);
      view.fillRect(def.x, top, def.width, def.height);
      view.lineStyle(2, palette.ledgeLine, 0.6);
      view.strokeRect(def.x, top, def.width, def.height);
      if (def.breakable) {
        // 裂紋
        view.lineStyle(2, 0xf1c66d, 0.55);
        for (let y = top + 30; y < G - 20; y += 70) {
          view.beginPath();
          view.moveTo(def.x + 8, y);
          view.lineTo(def.x + def.width / 2, y + 22);
          view.lineTo(def.x + def.width - 10, y + 8);
          view.lineTo(def.x + def.width / 2 + 6, y + 44);
          view.strokePath();
        }
      } else {
        view.fillStyle(palette.groundTop, 1);
        view.fillRect(def.x, top, def.width, 8);
      }
      this.blockViews[index] = view;
    });

    // 水池：有星潛時池底是實的，可以游過去
    const canDive = hasAbility(this.run, 'starDive');
    this.night.pools.forEach(({ from, to, depth }) => {
      if (canDive) {
        const floor = this.add.rectangle(from, G + depth, to - from, 40, 0x000000, 0).setOrigin(0);
        this.physics.add.existing(floor, true);
        this.poolFloors.add(floor);
      }
      const water = this.add.graphics().setDepth(11);
      water.fillStyle(this.night.id === 'ink-tower' ? 0x101014 : 0x1c3a5a, 0.72);
      water.fillRect(from, G + 14, to - from, GAME_HEIGHT - G);
      water.lineStyle(2, 0xbfd8ff, 0.5);
      for (let x = from; x < to; x += 40) water.lineBetween(x, G + 16, x + 20, G + 12);
      art.fillStyle(palette.ground, 1);
      art.fillRect(from, G + depth + 4, to - from, GAME_HEIGHT);
    });

    // 墨鉤
    this.night.hooks.forEach(({ x, y }) => {
      art.lineStyle(2, palette.ledgeLine, 0.5);
      art.lineBetween(x, 0, x, y - 14);
      art.fillStyle(0x1a1a1e, 1);
      art.fillCircle(x, y, 14);
      art.lineStyle(3, 0xf1c66d, 0.9);
      art.strokeCircle(x, y, 14);
    });

    this.terrainFx = this.add.graphics().setDepth(11);
    this.inkLine = this.add.graphics().setDepth(12);
  }

  private createLampStands() {
    this.night.lamps.forEach((stand) => {
      const view = this.add.image(stand.x, G, 'n1-lamp').setOrigin(0.5, 1).setDepth(6);
      this.lampViews.set(stand.id, view);
      const glow = this.add.image(stand.x, G - 128, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD)
        .setDepth(6).setScale(0.6).setAlpha(0);
      glow.setName(`${stand.id}-glow`);
    });
  }

  private refreshLampViews() {
    this.night.lamps.forEach((stand) => {
      const glow = this.children.getByName(`${stand.id}-glow`) as Phaser.GameObjects.Image | null;
      glow?.setAlpha(this.litLamps.has(stand.id) ? 0.95 : 0);
    });
  }

  private createEnemies() {
    this.night.enemies.forEach((spawn) => {
      const texture = this.textures.exists(spawn.look.texture) ? spawn.look.texture : 'fog-straw-doll-model';
      const sprite = this.add.image(spawn.x, G, texture).setOrigin(0.5, 0.97).setDepth(7);
      const sourceHeight = this.textures.get(texture).getSourceImage().height || 512;
      const baseScale = (spawn.look.height / sourceHeight) * spawn.scale;
      sprite.setScale(baseScale);
      if (spawn.archetype.shelled) sprite.setTint(0x9fb0b4);
      else if (spawn.look.tint !== undefined) sprite.setTint(spawn.look.tint);
      const shell = this.add.graphics().setDepth(8);
      const glint = this.add.image(spawn.x, G - 140, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD)
        .setDepth(9).setScale(0.18).setAlpha(0);
      this.enemies.push({
        spawn, brain: createEnemyBrain(spawn.archetype), sprite, shell, glint, x: spawn.x, baseScale, pushVelocity: 0,
      });
    });
    this.night.moths.forEach(({ x, y }) => {
      const glow = this.add.image(0, 0, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD).setScale(0.22).setAlpha(0.8);
      const wings = this.add.graphics();
      wings.fillStyle(0xd8d0b8, 0.85);
      wings.fillEllipse(-10, -2, 20, 12);
      wings.fillEllipse(10, -2, 20, 12);
      wings.fillStyle(0x3b3428, 1);
      wings.fillEllipse(0, 0, 7, 16);
      const view = this.add.container(x, y, [glow, wings]).setDepth(9);
      this.moths.push({ state: { x, y, homeX: x, homeY: y, health: MOTH.health }, view, alive: true, nextHurtAt: 0 });
    });
  }

  private createBoss() {
    this.stoneGateGlow = this.add.image(this.night.exitX, G - 170, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD)
      .setDepth(4).setScale(2.2).setAlpha(0);
    const gate = this.add.graphics().setDepth(4);
    gate.fillStyle(this.night.palette.ledge, 1);
    gate.fillRect(this.night.exitX - 110, G - 360, 40, 360);
    gate.fillRect(this.night.exitX + 70, G - 360, 40, 360);
    gate.fillRect(this.night.exitX - 130, G - 390, 260, 40);
    gate.lineStyle(2, this.night.palette.ledgeLine, 0.35);
    gate.strokeRect(this.night.exitX - 70, G - 350, 140, 350);

    this.bossCrack = this.add.graphics().setDepth(6).setBlendMode(Phaser.BlendModes.ADD);
    const look = this.night.boss.look;
    this.bossSprite = this.add.image(this.bossX, G + 6, look.texture).setOrigin(0.5, 1)
      .setDepth(7).setScale(this.bossScale).setTint(look.tint ?? 0x8a9190);
    this.bossHeart = this.add.graphics().setDepth(8);
    this.arenaWall = this.add.graphics().setDepth(7).setVisible(false);
    this.arenaWall.fillStyle(0x1c2224, 1);
    this.arenaWall.fillRect(this.night.arenaLeft - 30, G - 420, 40, 420);
    this.arenaWall.lineStyle(2, 0xc6a568, 0.5);
    this.arenaWall.strokeRect(this.night.arenaLeft - 30, G - 420, 40, 420);
  }

  private createPlayer() {
    this.player = this.physics.add.sprite(this.night.heroStartX, G, 'white-cat-clean', 0)
      .setOrigin(0.5, 1).setScale(HERO_SCALE).setDepth(10);
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    body.setSize(140, 290).setOffset(186, 210);
    body.setCollideWorldBounds(false);
    body.setMaxVelocity(900, 900);
    this.physics.add.collider(this.player, this.ground);
    const oneWay = (playerObject: unknown, platformObject: unknown) => {
      const hero = (playerObject as Phaser.Physics.Arcade.Sprite).body as Phaser.Physics.Arcade.Body;
      const platform = (platformObject as Phaser.GameObjects.Rectangle).body as Phaser.Physics.Arcade.StaticBody;
      return hero.velocity.y >= 0 && hero.prev.y + hero.height <= platform.top + 12;
    };
    this.physics.add.collider(this.player, this.ledges, undefined, oneWay);
    this.physics.add.collider(this.player, this.veiled, undefined, (playerObject, platformObject) =>
      veiledPlatformSolid(this.raised, this.lastRaisedAt, this.now) && oneWay(playerObject, platformObject));
    this.physics.add.collider(this.player, this.blocks, undefined, (_playerObject, blockObject) =>
      !this.brokenBlocks.has((blockObject as Phaser.GameObjects.Rectangle).getData('blockIndex') as number));
    this.physics.add.collider(this.player, this.poolFloors);

    if (!this.anims.exists('n1-cat-run')) {
      this.anims.create({
        key: 'n1-cat-run',
        frames: [{ key: 'white-cat-clean', frame: 1 }, { key: 'white-cat-clean', frame: 2 }],
        frameRate: 9, repeat: -1,
      });
    }
    // Kai 的拆件圖做成的骨架動畫；圖沒載到時退回舊的單張圖
    this.catRig = CatRigView.available(this) ? new CatRigView(this, this.player.x, this.player.y).setDepth(10) : null;
    if (this.catRig) this.player.setVisible(false);
    this.lanternGlow = this.add.image(this.player.x, this.player.y - 60, 'n1-glow')
      .setBlendMode(Phaser.BlendModes.ADD).setDepth(11);
    this.slash = this.add.graphics().setDepth(12).setBlendMode(Phaser.BlendModes.ADD);
  }

  private createDarkness() {
    this.darkness = this.add.renderTexture(0, 0, GAME_WIDTH, GAME_HEIGHT).setOrigin(0).setScrollFactor(0).setDepth(30);
    this.lightBrush = this.make.image({ key: 'n1-light-mask', add: false }).setOrigin(0.5);
  }

  private createHud() {
    this.hud = this.add.graphics().setScrollFactor(0).setDepth(100);
    this.sandText = addText(this, 58, 104, '', 14, '#e5e0d5', { fontFamily: SERIF }).setOrigin(0, 0.5).setScrollFactor(0).setDepth(100);
    this.messageText = addText(this, GAME_WIDTH / 2, GAME_HEIGHT - 120, '', 17, '#f3e7d1', {
      fontFamily: SERIF, align: 'center', wordWrap: { width: 860 },
      shadow: { color: '#05080c', blur: 10, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5).setScrollFactor(0).setDepth(101).setAlpha(0);
    this.hintText = addText(this, GAME_WIDTH / 2, GAME_HEIGHT - 76, '', 15, '#d8cdb6', {
      fontFamily: SERIF, align: 'center',
      shadow: { color: '#05080c', blur: 8, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5).setScrollFactor(0).setDepth(101).setAlpha(0);
    this.promptText = addText(this, 0, 0, '', 14, '#f1c66d', {
      fontFamily: SERIF, align: 'center', shadow: { color: '#05080c', blur: 8, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5, 1).setDepth(101).setVisible(false);
    this.bossBar = this.add.graphics().setScrollFactor(0).setDepth(100).setVisible(false);
    addText(this, 58, 130, `${this.night.ordinal}　${this.night.area}`, 13, '#b9ad94', { fontFamily: SERIF })
      .setOrigin(0, 0.5).setScrollFactor(0).setDepth(100);
    this.bossName = addText(this, GAME_WIDTH / 2, GAME_HEIGHT - 58, this.bossDef.name, 16, '#e9dcc0', { fontFamily: SERIF })
      .setOrigin(0.5).setScrollFactor(0).setDepth(100).setVisible(false);
  }

  private createPausePanel() {
    const shade = this.add.rectangle(0, 0, GAME_WIDTH, GAME_HEIGHT, 0x05080c, 0.72).setOrigin(0);
    const title = addText(this, GAME_WIDTH / 2, 260, '暫停', 30, '#f1e7d0', { fontFamily: SERIF }).setOrigin(0.5);
    const help = addText(this, GAME_WIDTH / 2, 360, [
      'A / D 移動　Space 跳躍　Shift 閃避',
      'X 提燈斬（三段連擊）　C 星火　按住 V 舉燈　E 燈臺／墨線　Q 篇章',
      `已得能力：${this.abilityNames() || '還沒有'}`,
      'Esc 繼續　・　M 回主選單',
    ].join('\n'), 16, '#cfc5b1', { fontFamily: SERIF, align: 'center', lineSpacing: 12 }).setOrigin(0.5);
    this.soundText = addText(this, GAME_WIDTH / 2, 470, this.soundLabel(), 16, '#d2b77d', { fontFamily: SERIF }).setOrigin(0.5);
    this.pausePanel = this.add.container(0, 0, [shade, title, help, this.soundText]).setScrollFactor(0).setDepth(200).setVisible(false);
  }

  private abilityNames() {
    return (Object.keys(ABILITIES) as AbilityId[]).filter((id) => hasAbility(this.run, id))
      .map((id) => ABILITIES[id].name).join('、');
  }

  private sfx(id: SfxId, volume = 1) {
    if (this.muted) return;
    const manager = this.sound as Phaser.Sound.WebAudioSoundManager;
    if (!manager.context) return;
    if (manager.context.state === 'suspended') void manager.context.resume();
    playSfx(manager.context, manager.destination, id, volume);
  }

  private startNightAmbience() {
    if (this.muted || this.ambience) return;
    const manager = this.sound as Phaser.Sound.WebAudioSoundManager;
    this.ambience = startAmbience(manager.context, manager.destination, ambienceFor(this.night.index));
    this.ambienceTense = false;
  }

  private stopNightAmbience() {
    this.ambience?.stop();
    this.ambience = null;
  }

  /** 頭目醒著時，風聲變緊 */
  private updateAmbience() {
    const tense = this.bossActive();
    if (tense === this.ambienceTense) return;
    this.ambienceTense = tense;
    this.ambience?.setTension(tense);
  }

  /** 扣掉暫停時間的遊戲時間 */
  private get now() {
    return this.time.now - this.pausedTotal;
  }

  private freezeWorld(frozen: boolean) {
    if (frozen) {
      this.pausedAt = this.time.now;
      this.physics.world.pause();
      this.time.paused = true;
      this.tweens.pauseAll();
    } else {
      this.pausedTotal += this.time.now - this.pausedAt;
      this.time.paused = false;
      this.tweens.resumeAll();
      this.physics.world.resume();
    }
  }

  private get maxHealth() {
    return maxHealthFor(this.profile, BASE_HEALTH);
  }

  private get maxEnergy() {
    return maxLanternEnergyFor(this.profile, BASE_ENERGY);
  }

  private soundLabel() {
    return `N　音效：${this.muted ? '關' : '開'}`;
  }

  private has(id: AbilityId) {
    return hasAbility(this.run, id);
  }

  private bindInput() {
    this.keys = this.input.keyboard!.addKeys('A,D,LEFT,RIGHT,SPACE,W,UP,X,J,C,K,V,L,SHIFT,Q,E') as KeyMap;
    const onDown = (event: KeyboardEvent) => this.handleKeyDown(event);
    const onUp = (event: KeyboardEvent) => this.handleKeyUp(event);
    this.input.keyboard!.on('keydown', onDown);
    this.input.keyboard!.on('keyup', onUp);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      this.input.keyboard?.off('keydown', onDown);
      this.input.keyboard?.off('keyup', onUp);
    });
  }

  // ───────────────────────── 輸入 ─────────────────────────

  private handleKeyDown(event: KeyboardEvent) {
    if (event.repeat) return;
    this.usingPad = false;
    if (import.meta.env.DEV && event.code === 'F1') {
      event.preventDefault();
      const world = this.physics.world;
      if (!world.debugGraphic) world.createDebugGraphic();
      world.drawDebug = !world.drawDebug;
      world.debugGraphic.setVisible(world.drawDebug);
      if (!world.drawDebug) world.debugGraphic.clear();
      return;
    }
    if (import.meta.env.DEV && event.code === 'F2' && !this.resolved) {
      // 開發用：直接打倒這一夜的頭目，測試整趟旅程
      event.preventDefault();
      this.boss = { ...this.boss, mode: 'idle', health: 1, phase: 3, shellIntact: false };
      this.hitBoss(999, this.now);
      return;
    }
    if (this.lampMenu) {
      if (event.code === 'Escape' || event.code === 'KeyE') this.closeLampMenu();
      else if (event.code === 'Digit1' || event.code === 'Digit2' || event.code === 'Digit3') this.buyFromLampMenu(Number(event.code.slice(5)) - 1);
      else if (event.code === 'KeyW' || event.code === 'ArrowUp') this.moveLampMenu(-1);
      else if (event.code === 'KeyS' || event.code === 'ArrowDown') this.moveLampMenu(1);
      else if (event.code === 'Space' || event.code === 'Enter' || event.code === 'KeyX') this.buyFromLampMenu(this.lampMenuIndex);
      return;
    }
    if (event.code === 'Escape' && !this.resolved) {
      this.togglePause();
      return;
    }
    if (this.paused) {
      if (event.code === 'KeyM') this.scene.start('MenuScene');
      if (event.code === 'KeyN') {
        this.muted = !this.muted;
        saveSfxMuted(this.muted);
        if (this.muted) this.stopNightAmbience(); else this.startNightAmbience();
        this.soundText.setText(this.soundLabel());
        this.sfx('menu');
      }
      return;
    }
    if (this.resolved) return;
    switch (event.code) {
      case 'Space': case 'KeyW': case 'ArrowUp':
        this.jumpBufferedAt = this.now;
        break;
      case 'ShiftLeft': case 'ShiftRight': case 'KeyL':
        this.tryDash();
        break;
      case 'KeyX': case 'KeyJ':
        this.tryAttack();
        break;
      case 'KeyC': case 'KeyK':
        this.tryStarfire();
        break;
      case 'KeyQ':
        this.tryChapterSkill();
        break;
      case 'KeyE':
        this.tryInteract();
        break;
      default:
        break;
    }
  }

  private handleKeyUp(event: KeyboardEvent) {
    if (event.code !== 'Space' && event.code !== 'KeyW' && event.code !== 'ArrowUp') return;
    this.cutJump();
  }

  private cutJump() {
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    if (this.now >= this.dashUntil) body.setVelocityY(cutJumpVelocity(body.velocity.y));
  }

  private readPad() {
    const pad = this.input.gamepad?.pad1;
    const current: PadButtons = {
      jump: Boolean(pad?.A),
      dash: (pad?.L1 ?? 0) > 0.45 || Boolean(pad?.buttons[4]?.pressed),
      melee: Boolean(pad?.X),
      starfire: Boolean(pad?.Y),
      skill: Boolean(pad?.B),
      interact: Boolean(pad?.up),
      pause: Boolean(pad?.buttons[9]?.pressed),
      raise: Boolean(pad?.buttons[7]?.pressed),
    };
    const pressed = Object.fromEntries(
      Object.entries(current).map(([name, down]) => [name, down && !this.previousPad[name as keyof PadButtons]]),
    ) as PadButtons;
    const released = { jump: !current.jump && this.previousPad.jump };
    this.previousPad = current;
    if (pad && (Object.values(current).some(Boolean) || Math.abs(pad.leftStick.x) > 0.3)) this.usingPad = true;
    return { pad, current, pressed, released };
  }

  private togglePause() {
    this.paused = !this.paused;
    this.pausePanel.setVisible(this.paused);
    this.freezeWorld(this.paused);
  }

  // ───────────────────────── 主迴圈 ─────────────────────────

  update(rawTime: number, delta: number) {
    const time = rawTime - this.pausedTotal;
    const pad = this.readPad();
    if (pad.pressed.pause && !this.resolved) this.togglePause();
    this.updateBackground(time);
    this.updateAmbience();
    if (this.lampMenu) {
      if (pad.pressed.interact || pad.pressed.pause || pad.pressed.dash) this.closeLampMenu();
      else if (pad.pressed.melee) this.moveLampMenu(1);
      else if (pad.pressed.jump) this.buyFromLampMenu(this.lampMenuIndex);
      return;
    }
    if (this.paused) return;
    if (time < this.hitStopUntil) {
      this.physics.world.pause();
      return;
    }
    if (this.physics.world.isPaused && !this.paused) this.physics.world.resume();
    if (this.resolved) {
      this.drawDarkness();
      return;
    }

    if (pad.pressed.jump) this.jumpBufferedAt = time;
    if (pad.released.jump) this.cutJump();
    if (pad.pressed.dash) this.tryDash();
    if (pad.pressed.melee) this.tryAttack();
    if (pad.pressed.starfire) this.tryStarfire();
    if (pad.pressed.skill) this.tryChapterSkill();
    if (pad.pressed.interact) this.tryInteract();

    this.updatePlayer(time, delta, pad.pad?.leftStick.x ?? 0, pad.current.raise);
    this.updateCombo(time);
    this.updateHazards(time);
    this.updateEnemies(time, delta);
    this.updateMoths(time, delta);
    this.updateStarfires(time, delta);
    this.updatePickups(time, delta);
    this.updateLostSand(time);
    this.updateLamps();
    this.updateHints();
    this.updateBoss(time, delta);
    this.drawDarkness();
    this.drawHud();
  }

  private updateBackground(time: number) {
    const scrollX = this.cameras.main.scrollX;
    this.farLayer.tilePositionX = scrollX * 0.1;
    this.midLayer.tilePositionX = scrollX * 0.4;
    this.fgLayer.tilePositionX = scrollX * 1.2;
    this.fogLayers.forEach((fog, index) => {
      fog.tilePositionX = scrollX * (0.5 + index * 0.4) + time * (0.006 + index * 0.004);
    });
  }

  private updatePlayer(time: number, delta: number, stickX: number, padRaise: boolean) {
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const grounded = body.blocked.down || body.touching.down;
    if (grounded) {
      this.lastGroundedAt = time;
      this.jumpCount = 0;
      this.airDashUsed = false;
      if (this.isOverGround(this.player.x) && this.sinkDepth === 0 && !this.swimming) this.lastSafeX = this.player.x;
    }
    const sand = quicksandEffect(grounded ? quicksandAt(this.night.quicksand, this.player.x) : null, this.has('sandWalk'));
    this.updateTerrain(time, delta, grounded, sand.sinkPxPerSecond);

    const left = this.keys.A.isDown || this.keys.LEFT.isDown || stickX < -0.3;
    const right = this.keys.D.isDown || this.keys.RIGHT.isDown || stickX > 0.3;
    const input = (right ? 1 : 0) - (left ? 1 : 0);

    // 舉燈：持續消耗燈火
    const wantsRaise = (this.keys.V.isDown || padRaise) && this.energy > 0;
    if (wantsRaise) {
      this.energy = Math.max(0, this.energy - ACTION_RULES.lanternHoldDrainPerSecond * (delta / 1_000));
      this.lastRaisedAt = time;
    } else {
      this.energy = Math.min(this.maxEnergy, this.energy + ACTION_RULES.lanternRegenPerSecond * 0.35 * (delta / 1_000));
    }
    if (wantsRaise && !this.raised) this.showHintOnce(-1, '');
    this.raised = wantsRaise;

    const dashing = time < this.dashUntil;
    if (time < this.zipUntil && this.zipHook) {
      this.updateZip(time);
    } else if (dashing) {
      body.setAllowGravity(false);
      body.setVelocity(this.dashDirection * DASH_SPEED, 0);
      if (Math.floor(time / 40) % 2 === 0) this.spawnAfterimage();
    } else {
      body.setAllowGravity(true);
      if (time < this.hurtUntil) {
        // 受傷擊退中不接受方向鍵
      } else {
        const attacking = this.combo.phase === 'windup' || this.combo.phase === 'active';
        const speed = (attacking && grounded ? ACTION_RULES.walkSpeed * 0.25 : ACTION_RULES.walkSpeed)
          * sand.speedMultiplier * (this.swimming ? 0.7 : 1);
        body.setVelocityX(input * speed);
        if (input !== 0 && !attacking) this.facing = input;
      }

      // 走下平台沒跳過，也算用掉第一跳；有紙鳶才有第二跳
      const jumpsUsed = this.jumpCount === 0 && !grounded && time - this.lastGroundedAt > ACTION_RULES.coyoteTimeMs ? 1 : this.jumpCount;
      if (hasBufferedJump(this.jumpBufferedAt, time)) {
        if (this.swimming) {
          // 星潛：在水裡按跳躍往上划
          body.setVelocityY(-420);
          this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
          this.sfx('splash', 0.5);
          this.ring(this.player.x, this.player.y - 10, 0xbfd8ff, 50);
        } else if (canJumpFromGroundGrace(grounded, this.lastGroundedAt, time) && this.jumpCount === 0) {
          body.setVelocityY(ACTION_RULES.jumpVelocity * sand.jumpMultiplier);
          this.jumpCount = 1;
          this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
          this.sinkDepth = 0;
          this.dust(this.player.x, G);
          this.sfx('jump');
        } else if (jumpsUsed < maxJumps(this.has('paperKite')) && !grounded) {
          body.setVelocityY(ACTION_RULES.doubleJumpVelocity);
          this.jumpCount = 2;
          this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
          this.sfx('jump', 0.8);
          this.ring(this.player.x, this.player.y - 20, 0xf1c66d);
        }
      }
    }

    // 掉進坑（或被深流沙吞下去）：扣血，回到最後站穩的地方
    if (this.player.y > GAME_HEIGHT + 120 || this.sinkDepth >= QUICKSAND_SINK_LIMIT_PX) {
      this.player.setPosition(this.lastSafeX - this.facing * 40, G - 4);
      body.setVelocity(0, 0);
      this.sinkDepth = 0;
      this.zipHook = null;
      this.sfx('fall');
      this.hurtPlayer(ACTION_RULES.fallDamage, 0, true);
    }
    if (dashing && this.has('puppetThrust')) this.tryBreakWalls();
    if (this.arenaLocked && this.player.x < this.night.arenaLeft + 20) {
      this.player.x = this.night.arenaLeft + 20;
      body.setVelocityX(Math.max(0, body.velocity.x));
    }
    this.player.x = Phaser.Math.Clamp(this.player.x, 20, this.night.width - 20);
    if (this.zipHook === null && this.inkLine.alpha === 1) this.inkLine.clear();

    // 畫面
    this.player.setFlipX(this.facing < 0);
    if (time < this.poseUntil) {
      this.player.anims.stop();
      this.player.setFrame(this.poseFrame);
    } else if (dashing) {
      this.player.anims.stop();
      this.player.setFrame(2);
    } else if (!grounded) {
      this.player.anims.stop();
      this.player.setFrame(3);
    } else if (Math.abs(body.velocity.x) > 20) {
      if (this.player.anims.currentAnim?.key !== 'n1-cat-run' || !this.player.anims.isPlaying) this.player.play('n1-cat-run');
    } else {
      this.player.anims.stop();
      this.player.setFrame(0);
    }
    const breathe = grounded && Math.abs(body.velocity.x) < 20 && time >= this.poseUntil ? Math.sin(time / 520) * 0.012 : 0;
    this.player.setScale(HERO_SCALE, HERO_SCALE * (1 + breathe));
    const flicker = time < this.invulnerableUntil && time >= this.dashUntil && Math.floor(time / 70) % 2 === 0;
    this.player.setAlpha(flicker ? 0.45 : 1);
    if (this.catRig) {
      this.updateCatRig(time, dashing, grounded, body);
      this.catRig.setAlpha(flicker ? 0.45 : 1);
    }

    const radius = lanternLightRadius(this.energy, this.raised);
    let lanternX = this.player.x + this.facing * 26;
    let lanternY = this.player.y - (this.raised ? 112 : 58);
    if (this.catRig) {
      const ring = this.catRig.boneWorld('lantern');
      lanternX = ring.x;
      lanternY = ring.y + 9;
    }
    this.lanternGlow.setPosition(lanternX, lanternY).setScale((radius / 128) * 0.9)
      .setAlpha(0.42 + Math.sin(time / 180) * 0.04 + (this.raised ? 0.18 : 0));

    this.veiledViews.forEach((view) => {
      const solid = veiledPlatformSolid(this.raised, this.lastRaisedAt, time);
      const fading = !this.raised && solid ? 0.35 + 0.65 * (1 - (time - this.lastRaisedAt) / COMBAT_FEEL.veiledPlatformLingerMs) : 1;
      view.setAlpha(solid ? fading : 0.05);
    });
  }

  private isOverGround(x: number) {
    const onGround = this.night.ground.some(({ from, to }) => x > from + 30 && x < to - 30);
    const onBlock = this.night.blocks.some((block, index) => !block.breakable && !this.brokenBlocks.has(index)
      && x > block.x + 10 && x < block.x + block.width - 10);
    return onGround || onBlock;
  }

  /** 流沙下陷、水池游泳的畫面與物理 */
  private updateTerrain(time: number, delta: number, grounded: boolean, sinkPxPerSecond: number) {
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    this.terrainFx.clear();
    if (sinkPxPerSecond > 0 && grounded) {
      this.sinkDepth = Math.min(QUICKSAND_SINK_LIMIT_PX, this.sinkDepth + sinkPxPerSecond * (delta / 1_000));
      if (this.sinkDepth > 8) this.showHintOnce(-10, '深流沙會把你吞下去　・　快跳出來');
    } else if (!grounded || sinkPxPerSecond === 0) {
      this.sinkDepth = Math.max(0, this.sinkDepth - 120 * (delta / 1_000));
    }
    if (this.sinkDepth > 0) {
      this.terrainFx.fillStyle(0x8a6a3c, 0.95);
      this.terrainFx.fillEllipse(this.player.x, G - this.sinkDepth / 2, 90, this.sinkDepth + 12);
    }

    const pool = this.night.pools.find(({ from, to }) => this.player.x > from && this.player.x < to);
    const inWater = Boolean(pool) && this.player.y > G + 10 && this.has('starDive');
    if (inWater !== this.swimming) {
      this.swimming = inWater;
      body.setGravityY(inWater ? -880 : 0);
      if (inWater) {
        this.ring(this.player.x, G + 12, 0xbfd8ff, 80);
        this.sfx('splash');
        this.showHintOnce(-11, '星潛　・　在水裡按跳躍往上划');
      }
    }
    if (this.swimming) {
      body.setMaxVelocityY(260);
      this.jumpCount = 1;
      this.airDashUsed = false;
      if (Math.floor(time / 300) % 3 === 0) this.terrainFx.fillStyle(0xbfd8ff, 0.5).fillCircle(this.player.x + 10, this.player.y - 70, 3);
    } else {
      body.setMaxVelocityY(900);
    }
  }

  /** 影偶：閃避撞上裂牆就把牆撞碎 */
  private tryBreakWalls() {
    const front = this.player.x + this.facing * 24;
    this.night.blocks.forEach((block, index) => {
      if (!block.breakable || this.brokenBlocks.has(index)) return;
      const wallX = this.facing > 0 ? block.x : block.x + block.width;
      if (!puppetBreaksWall(true, true, front, wallX, this.facing)) return;
      this.brokenBlocks.add(index);
      this.sfx('wallBreak');
      this.blockViews[index]?.destroy();
      this.burst(block.x + block.width / 2, G - block.height / 2, this.night.palette.ledgeLine, 30);
      this.hitStop(90);
      if (!this.reducedMotion) this.cameras.main.shake(180, 0.006);
      this.showHintOnce(-12, '影偶撞碎了裂牆');
    });
  }

  /** 墨線：空中靠近墨鉤按 E */
  private tryInkLine() {
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const grounded = body.blocked.down || body.touching.down;
    if (grounded || this.resolved) return false;
    const hook = nearestInkHook(this.night.hooks, this.player.x, this.player.y - 40, this.has('inkLine'));
    if (!hook) return false;
    this.zipHook = hook;
    this.zipUntil = this.now + 420;
    this.sfx('zip');
    this.dashUntil = 0;
    body.setAllowGravity(false);
    this.ring(hook.x, hook.y, 0xf1c66d, 60);
    return true;
  }

  private updateZip(time: number) {
    const hook = this.zipHook;
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    if (!hook) return;
    const dx = hook.x - this.player.x;
    const dy = hook.y + 60 - this.player.y;
    const distance = Math.hypot(dx, dy);
    this.inkLine.clear();
    this.inkLine.lineStyle(3, 0x111114, 1);
    this.inkLine.lineBetween(this.player.x, this.player.y - 60, hook.x, hook.y);
    this.inkLine.lineStyle(1, 0xf1c66d, 0.8);
    this.inkLine.lineBetween(this.player.x, this.player.y - 60, hook.x, hook.y);
    if (distance < 40 || time >= this.zipUntil - 16) {
      const launch = inkLineLaunch(this.player.x, this.player.y, { x: hook.x + Math.sign(dx || this.facing) * 200, y: hook.y });
      body.setAllowGravity(true);
      body.setVelocity(launch.vx, launch.vy);
      this.facing = Math.sign(launch.vx) || this.facing;
      this.zipHook = null;
      this.zipUntil = 0;
      this.jumpCount = 1;
      this.airDashUsed = false;
      this.tweens.add({ targets: this.inkLine, alpha: 0, duration: 160, onComplete: () => { this.inkLine.clear(); this.inkLine.setAlpha(1); } });
      return;
    }
    body.setAllowGravity(false);
    body.setVelocity((dx / distance) * 900, (dy / distance) * 900);
  }

  private lanternPoint() {
    return { x: this.player.x + this.facing * 26, y: this.player.y - (this.raised ? 112 : 58) };
  }

  private tryDash() {
    const now = this.now;
    if (this.resolved || now < this.nextDashAt || now < this.hurtUntil) return;
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const grounded = body.blocked.down || body.touching.down;
    if (!canAirDash(grounded || this.swimming, this.airDashUsed, this.has('mistStep'))) return;
    if (!grounded) this.airDashUsed = true;
    const left = this.keys.A.isDown || this.keys.LEFT.isDown;
    const right = this.keys.D.isDown || this.keys.RIGHT.isDown;
    this.dashDirection = right ? 1 : left ? -1 : this.facing;
    this.facing = this.dashDirection;
    this.dashUntil = now + COMBAT_FEEL.dashDurationMs;
    this.invulnerableUntil = Math.max(this.invulnerableUntil, now + COMBAT_FEEL.dashInvulnerableMs);
    this.nextDashAt = now + COMBAT_FEEL.dashDurationMs + COMBAT_FEEL.dashCooldownMs;
    this.combo = cancelCombo();
    this.dust(this.player.x, this.player.y);
    this.sfx('dash');
  }

  private tryAttack() {
    if (this.resolved || this.now < this.hurtUntil || this.now < this.dashUntil) return;
    const result = pressAttack(this.combo, this.now);
    this.combo = result.state;
    result.events.forEach((event) => this.onComboEvent(event.type, event.step));
  }

  private updateCombo(time: number) {
    const result = advanceCombo(this.combo, time);
    this.combo = result.state;
    result.events.forEach((event) => this.onComboEvent(event.type, event.step));
    if (this.combo.phase === 'active' && !this.combo.hitResolved) this.resolveMeleeHits();
  }

  private onComboEvent(type: 'swing' | 'hitWindow' | 'end', step: number) {
    if (type === 'swing') {
      this.pose(4, COMBAT_FEEL.comboWindupMs + COMBAT_FEEL.comboActiveMs + 120,
        isFinisher(step) ? 'attack3' : step % 2 === 1 ? 'attack1' : 'attack2');
      const body = this.player.body as Phaser.Physics.Arcade.Body;
      body.setVelocityX(this.facing * (isFinisher(step) ? 220 : 120));
      this.sfx('swing', isFinisher(step) ? 1.2 : 1);
    }
    if (type === 'hitWindow') this.drawSlash(step);
  }

  private drawSlash(step: number) {
    const x = this.player.x + this.facing * 46;
    const y = this.player.y - 56;
    const radius = isFinisher(step) ? 92 : 74;
    const start = this.facing > 0 ? -1.2 : Math.PI + 1.2;
    const end = this.facing > 0 ? 1.0 : Math.PI - 1.0;
    this.slash.clear();
    this.slash.lineStyle(isFinisher(step) ? 9 : 6, 0xffd98f, 0.95);
    this.slash.beginPath();
    this.slash.arc(x, y, radius, start, end, this.facing < 0);
    this.slash.strokePath();
    this.slash.lineStyle(2, 0xfff6de, 0.9);
    this.slash.beginPath();
    this.slash.arc(x, y, radius - 8, start, end, this.facing < 0);
    this.slash.strokePath();
    this.slash.setAlpha(1);
    this.tweens.killTweensOf(this.slash);
    this.tweens.add({ targets: this.slash, alpha: 0, duration: 160, delay: 40 });
  }

  /** 判定框：主角前方 130×110 */
  private meleeBox() {
    const width = isFinisher(this.combo.step) ? 150 : 130;
    const x = this.facing > 0 ? this.player.x + 6 : this.player.x - 6 - width;
    return new Phaser.Geom.Rectangle(x, this.player.y - 120, width, 115);
  }

  private resolveMeleeHits() {
    const box = this.meleeBox();
    const step = this.combo.step;
    const damage = comboDamageFor(step);
    let hitSomething = false;
    const now = this.now;

    this.enemies.forEach((enemy) => {
      if (enemy.brain.mode === 'dead') return;
      if (!Phaser.Geom.Rectangle.Overlaps(box, this.enemyBox(enemy))) return;
      hitSomething = true;
      this.hitEnemy(enemy, damage, isFinisher(step) ? COMBAT_FEEL.enemyKnockbackFinisherPx : COMBAT_FEEL.enemyKnockbackPx, now);
    });
    this.moths.forEach((moth) => {
      if (!moth.alive || !box.contains(moth.state.x, moth.state.y)) return;
      hitSomething = true;
      this.hitMoth(moth, damage);
    });
    if (this.bossActive() && Phaser.Geom.Rectangle.Overlaps(box, this.bossBox())) {
      hitSomething = true;
      this.hitBoss(damage, now);
    }

    if (hitSomething) {
      this.sfx(isFinisher(step) ? 'finisher' : 'hit');
      this.combo = markHitResolved(this.combo);
      this.energy = Math.min(this.maxEnergy, this.energy + ACTION_RULES.lanternEnergyOnHit);
      this.hitStop(isFinisher(step) ? COMBAT_FEEL.finisherHitStopMs : COMBAT_FEEL.hitStopMs);
      this.player.x -= this.facing * COMBAT_FEEL.playerRecoilPx;
      if (!this.reducedMotion) this.cameras.main.shake(isFinisher(step) ? 120 : 70, isFinisher(step) ? 0.004 : 0.0022);
    }
  }

  private tryStarfire() {
    const now = this.now;
    if (this.resolved || now < this.nextStarfireAt || now < this.hurtUntil) return;
    if (this.energy < COMBAT_FEEL.starfireCost) {
      this.showMessage('燈火不夠，星火點不起來', 900);
      return;
    }
    this.energy -= COMBAT_FEEL.starfireCost;
    this.nextStarfireAt = now + COMBAT_FEEL.starfireCooldownMs;
    this.pose(5, 260);
    const view = this.add.image(this.player.x + this.facing * 50, this.player.y - 64, 'n1-glow')
      .setBlendMode(Phaser.BlendModes.ADD).setScale(0.22).setDepth(12);
    this.starfires.push({ view, vx: this.facing * COMBAT_FEEL.starfireSpeed, bornAt: now });
  }

  private updateStarfires(time: number, delta: number) {
    this.starfires = this.starfires.filter((shot) => {
      shot.view.x += shot.vx * (delta / 1_000);
      shot.view.setScale(0.2 + Math.sin(time / 40) * 0.03);
      const point = new Phaser.Geom.Point(shot.view.x, shot.view.y);
      let hit = false;
      for (const enemy of this.enemies) {
        if (enemy.brain.mode !== 'dead' && this.enemyBox(enemy).contains(point.x, point.y)) {
          this.hitEnemy(enemy, chapterDamageFor(this.profile, COMBAT_FEEL.starfireDamage), COMBAT_FEEL.enemyKnockbackPx, time);
          hit = true;
          break;
        }
      }
      if (!hit) {
        for (const moth of this.moths) {
          if (moth.alive && Phaser.Math.Distance.Between(moth.state.x, moth.state.y, point.x, point.y) < 30) {
            this.hitMoth(moth, chapterDamageFor(this.profile, COMBAT_FEEL.starfireDamage));
            hit = true;
            break;
          }
        }
      }
      if (!hit && this.bossActive() && this.bossBox().contains(point.x, point.y)) {
        this.hitBoss(chapterDamageFor(this.profile, COMBAT_FEEL.starfireDamage), time);
        hit = true;
      }
      const expired = time - shot.bornAt > 900;
      if (hit || expired) {
        if (hit) this.ring(shot.view.x, shot.view.y, 0xffe2a0);
        shot.view.destroy();
        return false;
      }
      return true;
    });
  }

  private tryChapterSkill() {
    const now = this.now;
    if (this.resolved) return;
    if (!this.profile.qSkillUnlocked) {
      this.showMessage('篇章還沒取得　・　打倒石門守像後解鎖《石門之息》', 1_200);
      return;
    }
    if (now < this.nextSkillAt) return;
    if (this.energy < COMBAT_FEEL.chapterSkillCost) {
      this.showMessage('燈火不夠，篇章翻不開', 900);
      return;
    }
    this.energy -= COMBAT_FEEL.chapterSkillCost;
    this.nextSkillAt = now + 1_400;
    this.pose(5, 380);
    const area = new Phaser.Geom.Rectangle(this.player.x - 220, this.player.y - 160, 440, 170);
    this.ring(this.player.x, this.player.y - 40, 0xc6d7c9, 220);
    this.enemies.forEach((enemy) => {
      if (enemy.brain.mode !== 'dead' && Phaser.Geom.Rectangle.Overlaps(area, this.enemyBox(enemy))) {
        this.hitEnemy(enemy, chapterDamageFor(this.profile, COMBAT_FEEL.chapterSkillDamage), COMBAT_FEEL.enemyKnockbackFinisherPx, now);
      }
    });
    this.moths.forEach((moth) => { if (moth.alive && area.contains(moth.state.x, moth.state.y)) this.hitMoth(moth, 99); });
    if (this.bossActive() && Phaser.Geom.Rectangle.Overlaps(area, this.bossBox())) this.hitBoss(chapterDamageFor(this.profile, COMBAT_FEEL.chapterSkillDamage), now);
  }

  private pose(frame: number, durationMs: number, clip: CatClip = 'cast') {
    this.poseFrame = frame;
    this.poseClip = clip;
    this.poseUntil = this.now + durationMs;
    this.catRig?.play(clip, this.now, { durationMs, restart: true, blendMs: 60 });
  }

  /** 依目前狀態選骨架動作 */
  private updateCatRig(time: number, dashing: boolean, grounded: boolean, body: Phaser.Physics.Arcade.Body) {
    const rig = this.catRig!;
    let speed = 1;
    if (time < this.hurtUntil) rig.play('hurt', time, { blendMs: 50 });
    else if (time < this.poseUntil) rig.play(this.poseClip, time);
    else if (dashing) rig.play('dash', time, { blendMs: 50 });
    else if (!grounded) rig.play(body.velocity.y < 0 ? 'jump' : 'fall', time, { blendMs: 120 });
    else if (Math.abs(body.velocity.x) > 20) {
      rig.play('run', time, { blendMs: 110 });
      speed = Phaser.Math.Clamp(Math.abs(body.velocity.x) / 260, 0.6, 1.4);
    } else rig.play(this.raised ? 'cast' : 'idle', time, { blendMs: 160 });
    rig.update(time, this.player.x, this.player.y, this.facing, speed);
  }

  private hitStop(durationMs: number) {
    if (this.reducedMotion) return;
    this.hitStopUntil = Math.max(this.hitStopUntil, this.now + durationMs);
  }

  // ───────────────────────── 受傷與死亡 ─────────────────────────

  private hurtPlayer(amount: number, fromX: number, ignoreInvulnerable = false) {
    const now = this.now;
    if (this.resolved || (!ignoreInvulnerable && now < this.invulnerableUntil)) return;
    this.health = Math.max(0, this.health - amount);
    this.invulnerableUntil = now + COMBAT_FEEL.hurtInvulnerableMs;
    this.hurtUntil = now + 220;
    this.combo = cancelCombo();
    this.dashUntil = 0;
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const away = fromX === 0 ? -this.facing : Math.sign(this.player.x - fromX) || -this.facing;
    body.setVelocity(away * (COMBAT_FEEL.hurtKnockbackPx / 0.22), -260);
    this.hitStop(COMBAT_FEEL.hurtHitStopMs);
    this.sfx('hurt');
    this.player.setTint(0xff9d8a);
    this.catRig?.flash(0xff9d8a);
    this.time.delayedCall(140, () => { this.player.clearTint(); this.catRig?.flash(null); });
    if (!this.reducedMotion) this.cameras.main.shake(140, 0.005);
    if (this.health <= 0) this.die();
  }

  private die() {
    this.resolved = true;
    const drop = dropSandOnDeath(this.run, this.profile, this.night.index, this.lastSafeX);
    this.run = drop.run;
    this.profile = drop.profile;
    this.sandText.setText(`${this.profile.starSand}`);
    this.showMessage(drop.dropped > 0 ? `燈火熄了……　星沙 ${drop.dropped} 留在這裡` : '燈火熄了……', 1_600);
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    body.setVelocity(0, 0);
    this.tweens.add({ targets: this.catRig ? [this.player, this.catRig.container] : this.player, alpha: 0, duration: 700 });
    this.cameras.main.fadeOut(1_100, 3, 5, 8);
    this.time.delayedCall(1_200, () => {
      const lamp = this.currentLamp;
      this.run = {
        ...this.run,
        playerHealth: this.maxHealth,
        checkpoint: lamp ? { x: lamp.x, y: G, lanternEnergy: this.maxEnergy } : undefined,
      };
      this.registry.set('adventureRun', this.run);
      this.registry.set('adventureProfile', this.profile);
      // 倒下時存一次，關掉遊戲再回來也找得到遺沙
      saveAdventureCheckpoint(this.run, this.profile);
      this.scene.restart();
    });
  }

  // ───────────────────────── 燈臺修繕 ─────────────────────────

  private openLampMenu() {
    // 在燈臺休息也算把身上的星沙收好
    this.run = settleSand(this.run);
    this.registry.set('adventureRun', this.run);
    const shade = this.add.rectangle(0, 0, GAME_WIDTH, GAME_HEIGHT, 0x05080c, 0.68).setOrigin(0);
    const title = addText(this, GAME_WIDTH / 2, 200, '燈臺修繕', 28, '#f1e7d0', { fontFamily: SERIF }).setOrigin(0.5);
    this.lampMenuText = addText(this, GAME_WIDTH / 2, 380, '', 17, '#e2d7bf', {
      fontFamily: SERIF, align: 'center', lineSpacing: 18,
    }).setOrigin(0.5);
    const help = addText(this, GAME_WIDTH / 2, 560, this.usingPad
      ? 'A 修繕　・　X 換一項　・　十字鍵上 離開'
      : '1／2／3 或 Space 修繕　・　W／S 選擇　・　E 離開', 14, '#a99d86', { fontFamily: SERIF }).setOrigin(0.5);
    this.lampMenu = this.add.container(0, 0, [shade, title, this.lampMenuText, help]).setScrollFactor(0).setDepth(210);
    this.freezeWorld(true);
    this.promptText.setVisible(false);
    this.refreshLampMenu();
    this.sfx('menu');
  }

  private refreshLampMenu() {
    if (!this.lampMenu) return;
    const lines = UPGRADE_ORDER.map((id, index) => {
      const def = UPGRADES[id];
      const level = upgradeLevel(this.profile, id);
      const cost = nextUpgradeCost(this.profile, id);
      const marker = index === this.lampMenuIndex ? '▸ ' : '　';
      const price = cost === null ? '已修到最好' : `${cost} 星沙${this.profile.starSand < cost ? '（不夠）' : ''}`;
      return `${marker}${index + 1}　${def.name}　${'●'.repeat(level)}${'○'.repeat(def.costs.length - level)}\n${def.effect}　・　${price}`;
    });
    this.lampMenuText.setText([`身上的星沙　${this.profile.starSand}`, ...lines].join('\n\n'));
  }

  private moveLampMenu(step: number) {
    this.lampMenuIndex = (this.lampMenuIndex + step + UPGRADE_ORDER.length) % UPGRADE_ORDER.length;
    this.refreshLampMenu();
  }

  private buyFromLampMenu(index: number) {
    const id = UPGRADE_ORDER[index];
    if (!id) return;
    this.lampMenuIndex = index;
    const result = buyUpgrade(this.profile, id);
    if (!result.bought) {
      this.refreshLampMenu();
      return;
    }
    this.profile = result.profile;
    this.health = this.maxHealth;
    this.energy = this.maxEnergy;
    this.run = { ...this.run, playerHealth: this.maxHealth };
    this.registry.set('adventureProfile', this.profile);
    this.registry.set('adventureRun', this.run);
    saveAdventureProfile(this.profile);
    saveAdventureCheckpoint(this.run, this.profile);
    this.sfx('lamp');
    this.refreshLampMenu();
  }

  private closeLampMenu() {
    this.lampMenu?.destroy();
    this.lampMenu = null;
    this.freezeWorld(false);
  }

  // ───────────────────────── 遺沙 ─────────────────────────

  private createLostSand() {
    const lost = lostSandHere(this.run, this.night.index);
    if (!lost) return;
    const glow = this.add.circle(0, 0, 26, 0xf2d27a, 0.18).setBlendMode(Phaser.BlendModes.ADD);
    const grains = [-12, -4, 5, 13].map((dx, i) => this.add.image(dx, -6 - (i % 2) * 8, 'n1-sand')
      .setBlendMode(Phaser.BlendModes.ADD).setScale(0.9));
    const label = addText(this, 0, -44, `遺沙 ${lost.amount}`, 15, '#f2d9a0').setOrigin(0.5).setAlpha(0.85);
    this.lostSandView = this.add.container(lost.x, G - 18, [glow, ...grains, label]).setDepth(9);
  }

  private updateLostSand(time: number) {
    const view = this.lostSandView;
    if (!view) return;
    view.y = G - 18 + Math.sin(time / 380) * 4;
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    if (Math.abs(this.player.x - view.x) > LOST_SAND_PICKUP_PX || body.bottom < G - 80 || this.resolved) return;
    const result = recoverLostSand(this.run, this.profile);
    this.run = result.run;
    this.profile = result.profile;
    this.registry.set('adventureRun', this.run);
    this.registry.set('adventureProfile', this.profile);
    this.ring(view.x, G - 30, 0xf2d27a, 90);
    this.sfx('recover');
    view.destroy();
    this.lostSandView = null;
    if (result.recovered > 0) this.showMessage(`拾回遺沙　星沙 +${result.recovered}　・　點燈才算收好`, 2_000);
  }

  // ───────────────────────── 地形陷阱 ─────────────────────────

  private updateHazards(time: number) {
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    this.thornViews.forEach((view, index) => {
      const x = view.getData('x') as number;
      const width = view.getData('width') as number;
      const out = thornsOut(time, index * 500);
      view.clear();
      const height = out ? 34 : 8;
      view.fillStyle(out ? 0x3e2a2a : 0x2a2626, 1);
      for (let i = 0; i < width; i += 14) {
        view.fillTriangle(x + i, G, x + i + 14, G, x + i + 7, G - height);
      }
      if (out) {
        view.lineStyle(1, 0xc97878, 0.6);
        view.lineBetween(x, G - 2, x + width, G - 2);
      }
      const overlaps = this.player.x + 18 > x && this.player.x - 18 < x + width && body.bottom > G - height;
      if (out && overlaps) this.hurtPlayer(THORN_CYCLE.damage, x + width / 2);
    });
  }

  // ───────────────────────── 敵人 ─────────────────────────

  private enemyBox(enemy: EnemyActor) {
    const width = 70 * enemy.spawn.scale;
    const height = 110 * enemy.spawn.scale;
    return new Phaser.Geom.Rectangle(enemy.x - width / 2, G - height, width, height);
  }

  private updateEnemies(time: number, delta: number) {
    const lantern = this.lanternPoint();
    const radius = lanternLightRadius(this.energy, this.raised);
    this.enemies.forEach((enemy) => {
      if (enemy.brain.mode === 'dead') return;
      if (Math.abs(enemy.x - this.player.x) > 1_400) return;

      if (enemy.brain.shellIntact) {
        const lit = this.raised && Phaser.Math.Distance.Between(lantern.x, lantern.y, enemy.x, G - 60) <= radius;
        const exposure = exposeShell(enemy.brain, lit, delta, time, ACTION_RULES.shellBreakLightMs);
        enemy.brain = exposure.brain;
        this.drawShell(enemy, exposure.progress);
        if (exposure.broke) {
          this.showMessage('夜殼碎了　・　現在打它會造成兩倍傷害', 1_400);
          this.burst(enemy.x, G - 70, 0xdfe8e4, 16);
          enemy.shell.clear();
          if (enemy.spawn.look.tint !== undefined) enemy.sprite.setTint(enemy.spawn.look.tint);
          else enemy.sprite.clearTint();
        }
      }

      const step = stepEnemy(enemy.brain, enemy.spawn.archetype, {
        now: time, deltaMs: delta, x: enemy.x, playerX: this.player.x, playerY: this.player.y, enemyY: G,
        homeLeft: enemy.spawn.homeLeft, homeRight: enemy.spawn.homeRight,
      });
      enemy.brain = step.brain;
      enemy.x += step.velocityX * (delta / 1_000);
      if (enemy.pushVelocity !== 0) {
        enemy.x += enemy.pushVelocity * (delta / 1_000);
        enemy.pushVelocity *= 0.82;
        if (Math.abs(enemy.pushVelocity) < 8) enemy.pushVelocity = 0;
      }
      enemy.x = Phaser.Math.Clamp(enemy.x, enemy.spawn.homeLeft - 40, enemy.spawn.homeRight + 40);

      step.events.forEach((event) => {
        if (event.type === 'telegraph') {
          enemy.glint.setPosition(enemy.x - event.direction * 10, G - 120 * enemy.spawn.scale).setAlpha(1).setScale(0.05);
          this.tweens.add({ targets: enemy.glint, scale: 0.28, alpha: 0, duration: event.durationMs });
          this.tweens.add({
            targets: enemy.sprite, angle: -event.direction * 9, duration: event.durationMs * 0.8, ease: 'Sine.easeOut',
          });
        } else {
          this.tweens.add({ targets: enemy.sprite, angle: event.direction * 12, duration: 90, yoyo: true,
            onComplete: () => enemy.sprite.setAngle(0) });
          enemy.x += event.direction * event.lungePx;
          const reachX = enemy.x + event.direction * (event.reach / 2);
          const playerBody = this.player.body as Phaser.Physics.Arcade.Body;
          if (Math.abs(this.player.x - reachX) <= event.reach / 2 + 22 && playerBody.bottom > G - 140) {
            this.hurtPlayer(event.damage, enemy.x);
          }
        }
      });

      // 接觸傷害
      if (enemy.brain.mode !== 'stagger' && Phaser.Geom.Rectangle.Overlaps(this.enemyBox(enemy), this.playerBox())) {
        this.hurtPlayer(enemy.spawn.archetype.contactDamage, enemy.x);
      }

      enemy.sprite.setPosition(enemy.x, G + Math.sin(time / 300 + enemy.spawn.x) * 2);
      enemy.sprite.setFlipX(enemy.brain.facing > 0);
      const staggered = enemy.brain.mode === 'stagger';
      enemy.sprite.setScale(enemy.baseScale * (staggered ? 0.96 : 1), enemy.baseScale * (staggered ? 0.92 : 1));
      if (enemy.brain.shellIntact) this.drawShell(enemy, enemy.brain.shellExposureMs / ACTION_RULES.shellBreakLightMs);
    });
  }

  private drawShell(enemy: EnemyActor, progress: number) {
    const g = enemy.shell;
    g.clear();
    const cx = enemy.x;
    const cy = G - 62 * enemy.spawn.scale;
    g.fillStyle(0x1b2a33, 0.45);
    g.fillEllipse(cx, cy, 104 * enemy.spawn.scale, 136 * enemy.spawn.scale);
    g.lineStyle(2, 0x8fb2c4, 0.8);
    g.strokeEllipse(cx, cy, 104 * enemy.spawn.scale, 136 * enemy.spawn.scale);
    if (progress > 0) {
      g.lineStyle(4, 0xffe2a0, 0.95);
      g.beginPath();
      g.arc(cx, cy - 92 * enemy.spawn.scale, 14, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * progress);
      g.strokePath();
    }
  }

  private hitEnemy(enemy: EnemyActor, damage: number, knockbackPx: number, now: number) {
    const result = damageEnemyBrain(enemy.brain, enemy.spawn.archetype, damage, now);
    enemy.brain = result.brain;
    if (result.blockedByShell) {
      this.ring(enemy.x, G - 70, 0x8fb2c4, 40);
      this.showHintOnce(-2, '夜殼擋住了攻擊　・　按住 V 舉燈照它');
      return;
    }
    const direction = Math.sign(enemy.x - this.player.x) || this.facing;
    enemy.pushVelocity = direction * knockbackPx * 8;
    enemy.sprite.setTintFill(0xfff4e0);
    this.time.delayedCall(70, () => {
      if (enemy.brain.shellIntact) enemy.sprite.setTint(0x9fb0b4);
      else enemy.sprite.clearTint();
    });
    this.burst(enemy.x, G - 70, 0xffd98f, result.dealt >= 20 ? 12 : 7);
    this.damageNumber(enemy.x, G - 140 * enemy.spawn.scale, result.dealt);
    if (result.killed) this.killEnemy(enemy);
  }

  private killEnemy(enemy: EnemyActor) {
    enemy.shell.clear();
    this.tweens.add({
      targets: enemy.sprite, alpha: 0, scaleY: enemy.baseScale * 0.2, angle: 20, duration: 420, ease: 'Quad.easeIn',
    });
    this.burst(enemy.x, G - 60, 0xd7b77a, 20);
    for (let i = 0; i < enemy.spawn.archetype.lampShards; i += 1) this.dropPickup('shard', enemy.x + i * 16, G - 80);
    this.dropPickup('sand', enemy.x - 14, G - 90, enemy.spawn.archetype.starSand);
  }

  private updateMoths(time: number, delta: number) {
    const lantern = this.lanternPoint();
    this.moths.forEach((moth) => {
      if (!moth.alive) return;
      moth.state = stepMoth(moth.state, { x: lantern.x, y: lantern.y, raised: this.raised }, delta, time);
      moth.view.setPosition(moth.state.x, moth.state.y);
      const wings = moth.view.list[1] as Phaser.GameObjects.Graphics;
      wings.setScale(1, 0.55 + Math.abs(Math.sin(time / 60)) * 0.6);
      if (time > moth.nextHurtAt && Phaser.Math.Distance.Between(moth.state.x, moth.state.y, this.player.x, this.player.y - 60) < 46) {
        moth.nextHurtAt = time + 900;
        this.hurtPlayer(MOTH.contactDamage, moth.state.x);
      }
    });
  }

  private hitMoth(moth: MothActor, damage: number) {
    moth.state = { ...moth.state, health: moth.state.health - damage };
    this.burst(moth.state.x, moth.state.y, 0xe8dfc4, 6);
    if (moth.state.health <= 0) {
      moth.alive = false;
      this.tweens.add({ targets: moth.view, alpha: 0, scale: 0.3, duration: 300 });
      this.dropPickup('sand', moth.state.x, moth.state.y, MOTH.starSand);
    }
  }

  private dropPickup(kind: Pickup['kind'], x: number, y: number, amount = 1) {
    for (let i = 0; i < (kind === 'sand' ? Math.max(1, Math.ceil(amount / 2)) : 1); i += 1) {
      const view = this.add.image(x + i * 8, y, kind === 'shard' ? 'n1-shard' : 'n1-sand').setDepth(9)
        .setBlendMode(Phaser.BlendModes.ADD);
      view.setData('amount', kind === 'sand' ? Math.min(2, amount - i * 2) : 1);
      this.pickups.push({ kind, view, x: x + i * 8, y, vy: -220 - i * 20, bornAt: this.now });
    }
  }

  private updatePickups(time: number, delta: number) {
    this.pickups = this.pickups.filter((pickup) => {
      const dt = delta / 1_000;
      const toPlayer = Phaser.Math.Distance.Between(pickup.x, pickup.y, this.player.x, this.player.y - 50);
      if (time - pickup.bornAt > 350 && toPlayer < 160) {
        pickup.x += (this.player.x - pickup.x) * Math.min(1, dt * 9);
        pickup.y += (this.player.y - 50 - pickup.y) * Math.min(1, dt * 9);
      } else {
        pickup.vy = Math.min(500, pickup.vy + 900 * dt);
        pickup.y = Math.min(G - 12, pickup.y + pickup.vy * dt);
      }
      pickup.view.setPosition(pickup.x, pickup.y + Math.sin(time / 200 + pickup.x) * 2).setAngle(time / 8);
      if (toPlayer < 30) {
        this.sfx(pickup.kind === 'shard' ? 'shard' : 'sand');
        if (pickup.kind === 'shard') {
          this.energy = Math.min(this.maxEnergy, this.energy + COMBAT_FEEL.lampShardEnergy);
        } else {
          const result = collectStarSand(this.run, this.profile, pickup.view.getData('amount') as number);
          this.run = carrySand(result.run, result.starSand);
          this.profile = result.profile;
        }
        pickup.view.destroy();
        return false;
      }
      return true;
    });
  }

  // ───────────────────────── 燈臺與提示 ─────────────────────────

  private nearLamp() {
    return this.night.lamps.find((stand) => Math.abs(this.player.x - stand.x) < 80 && this.player.y > G - 80) ?? null;
  }

  private updateLamps() {
    const lamp = this.nearLamp();
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const hook = !(body.blocked.down || body.touching.down) && !this.zipHook
      ? nearestInkHook(this.night.hooks, this.player.x, this.player.y - 40, this.has('inkLine')) : null;
    if (hook) {
      this.promptText.setText(`${this.usingPad ? '十字鍵上' : 'E'}　墨線`).setPosition(hook.x, hook.y - 22).setVisible(true);
    } else if (lamp) {
      const key = this.usingPad ? '十字鍵上' : 'E';
      const resting = this.currentLamp?.id === lamp.id && this.health >= this.maxHealth && this.energy >= this.maxEnergy - 0.5;
      this.promptText.setText(resting ? `${key}　燈臺修繕` : `${key}　點燈・記錄旅途`).setPosition(lamp.x, G - 170).setVisible(true);
    } else {
      this.promptText.setVisible(false);
    }
  }

  private tryInteract() {
    if (this.tryInkLine()) return;
    const lamp = this.nearLamp();
    if (!lamp || this.resolved) return;
    if (this.currentLamp?.id === lamp.id && this.litLamps.has(lamp.id) && this.health >= this.maxHealth && this.energy >= this.maxEnergy - 0.5) {
      this.openLampMenu();
      return;
    }
    this.health = this.maxHealth;
    this.energy = this.maxEnergy;
    this.currentLamp = lamp;
    const firstTime = !this.litLamps.has(lamp.id);
    this.litLamps.add(lamp.id);
    this.refreshLampViews();
    this.ring(lamp.x, G - 128, 0xffe2a0, 120);
    this.sfx('lamp');
    this.run = settleSand({ ...this.run, playerHealth: this.maxHealth, checkpoint: { x: lamp.x, y: G, lanternEnergy: this.maxEnergy } });
    this.registry.set('adventureRun', this.run);
    this.registry.set('adventureProfile', this.profile);
    saveAdventureProfile(this.profile);
    const saved = saveAdventureCheckpoint(this.run, this.profile);
    if (firstTime && !this.lampsSpoken.has(lamp.id)) {
      this.lampsSpoken.add(lamp.id);
      this.speak([...lamp.lines, saved ? '燈火補滿　・　旅途已記錄' : '燈火補滿　・　這台裝置無法存檔'], 2_600);
    } else {
      this.showMessage(saved ? '燈火補滿　・　旅途已記錄' : '燈火補滿　・　這台裝置無法存檔', 1_400);
    }
  }

  private updateHints() {
    this.night.hints.forEach((hint, index) => {
      if (this.hintsShown.has(index) || this.player.x < hint.x) return;
      this.hintsShown.add(index);
      this.showHint(this.usingPad ? hint.padText : hint.text, 4_200);
    });
  }

  private showHintOnce(id: number, text: string) {
    if (!text || this.hintsShown.has(id)) return;
    this.hintsShown.add(id);
    this.showHint(text, 2_600);
  }

  private showHint(text: string, duration: number) {
    this.hintText.setText(text).setAlpha(1);
    this.tweens.killTweensOf(this.hintText);
    this.tweens.add({ targets: this.hintText, alpha: 0, delay: duration, duration: 400 });
  }

  private showMessage(text: string, duration: number) {
    this.messageText.setText(text).setAlpha(1);
    this.tweens.killTweensOf(this.messageText);
    this.tweens.add({ targets: this.messageText, alpha: 0, delay: duration, duration: 300 });
  }

  /** 依序顯示幾句台詞 */
  private speak(lines: readonly string[], perLineMs: number, onDone?: () => void) {
    lines.forEach((line, index) => {
      this.time.delayedCall(index * (perLineMs + 300), () => this.showMessage(line, perLineMs));
    });
    if (onDone) this.time.delayedCall(lines.length * (perLineMs + 300), onDone);
  }

  // ───────────────────────── 頭目 ─────────────────────────

  private slamReach() {
    return this.bossDef.attacks.slam?.reach ?? 360;
  }

  private bossActive() {
    return this.boss.mode !== 'dormant' && this.boss.mode !== 'awakening' && this.boss.mode !== 'defeated';
  }

  private bossBox() {
    return new Phaser.Geom.Rectangle(this.bossX - 120, G - 330 + this.bossSprite.y - (G + 6), 240, 330);
  }

  private heartPoint() {
    return { x: this.bossX, y: this.bossSprite.y - 190 };
  }

  private updateBoss(time: number, delta: number) {
    if (!this.arenaLocked && this.player.x > this.night.arenaGateX && this.boss.mode === 'dormant') {
      this.arenaLocked = true;
      this.arenaWall.setVisible(true).setAlpha(0);
      this.tweens.add({ targets: this.arenaWall, alpha: 1, duration: 400 });
      this.cameras.main.stopFollow();
      this.cameras.main.pan(this.night.arenaLeft + GAME_WIDTH / 2, GAME_HEIGHT / 2, 700, 'Sine.easeInOut');
      this.boss = awakenNightBoss(this.bossDef, this.boss, time);
      this.bossSprite.setTint(0xb7bdb8);
      this.tweens.add({ targets: this.bossSprite, y: G - 4, duration: 200, yoyo: true, repeat: 3 });
      if (!this.reducedMotion) this.cameras.main.shake(800, 0.004);
      this.speak(this.night.boss.lines.intro, 1_900);
      saveAdventureCheckpoint(this.run, this.profile);
    }
    if (this.boss.mode === 'dormant') return;

    const result = stepNightBoss(this.bossDef, this.boss, time);
    this.boss = result.state;
    result.events.forEach((event) => this.onBossEvent(event, time));

    if (this.boss.shellIntact) {
      const lantern = this.lanternPoint();
      const heart = this.heartPoint();
      const lit = this.raised && Phaser.Math.Distance.Between(lantern.x, lantern.y, heart.x, heart.y)
        <= lanternLightRadius(this.energy, true) + 40;
      const exposure = exposeNightBossShell(this.bossDef, this.boss, lit, delta, time);
      this.boss = exposure.state;
      if (exposure.broke) this.onBossEvent({ type: 'shellBroken' }, time);
    }

    this.drawBossTelegraph(time);
    this.updateRocks(time);
    this.updateMistWave(delta);
    this.updateCharge(time);
    this.drawBossHeart(time);

    // 頭目身體接觸
    if (this.bossActive() && this.boss.mode !== 'kneel' && this.boss.mode !== 'stagger'
      && Phaser.Geom.Rectangle.Overlaps(this.playerBox(), new Phaser.Geom.Rectangle(this.bossX - 80, G - 260, 160, 260))) {
      this.hurtPlayer(10, this.bossX);
    }
    this.bossSprite.setAlpha(1);
    if (!this.charge && this.bossActive()) this.bossSprite.setFlipX(this.player.x > this.bossX);
    this.drawBossBar();
  }

  private onBossEvent(event: BossEvent | { type: 'shellBroken' }, time: number) {
    switch (event.type) {
      case 'awakened':
        this.bossBar.setVisible(true);
        this.bossName.setVisible(true);
        this.bossSprite.clearTint();
        break;
      case 'telegraph':
        this.sfx('telegraph');
        this.telegraphAttack = event.attack;
        this.telegraphStartedAt = time;
        this.telegraphEndsAt = time + event.durationMs;
        if (event.attack === 'slam') {
          this.tweens.add({ targets: this.bossSprite, y: G - 24, duration: event.durationMs * 0.85, ease: 'Sine.easeOut' });
        } else if (event.attack === 'rockfall') {
          this.spawnRocks(event.count);
          this.tweens.add({ targets: this.bossSprite, angle: -3, duration: event.durationMs / 2, yoyo: true });
        } else if (event.attack === 'charge') {
          const { arenaLeft, arenaRight } = this.night;
          this.chargeTarget = this.player.x < this.bossX ? arenaLeft + 200 : arenaRight - 200;
          this.bossSprite.setFlipX(this.chargeTarget > this.bossX);
          this.tweens.add({ targets: this.bossSprite, angle: this.chargeTarget > this.bossX ? -6 : 6, duration: event.durationMs * 0.8 });
          this.showHintOnce(-20, `${this.bossDef.name}要衝過來了　・　跳起來或閃避`);
        } else if (event.attack === 'volley') {
          this.spawnVolleyMarks(event.count);
          this.tweens.add({ targets: this.bossSprite, y: G - 14, duration: event.durationMs * 0.7, ease: 'Sine.easeOut' });
        } else {
          this.tweens.add({ targets: this.bossSprite, scaleX: this.bossScale * 1.06, duration: event.durationMs, ease: 'Sine.easeIn' });
        }
        break;
      case 'strike':
        this.sfx(({ slam: 'slam', rockfall: 'rock', mistWave: 'mist', charge: 'charge', volley: 'volley' } as const)[event.attack]);
        this.telegraphAttack = null;
        this.bossCrack.clear();
        if (event.attack === 'slam') {
          this.tweens.killTweensOf(this.bossSprite);
          this.tweens.add({ targets: this.bossSprite, y: G + 6, duration: 70, ease: 'Quad.easeIn' });
          if (!this.reducedMotion) this.cameras.main.shake(260, 0.009);
          this.burst(this.bossX - 180, G - 10, 0xb6ab92, 14);
          this.burst(this.bossX + 180, G - 10, 0xb6ab92, 14);
          const body = this.player.body as Phaser.Physics.Arcade.Body;
          const grounded = body.blocked.down || body.touching.down || body.bottom > G - 18;
          if (groundSlamHits(this.bossX, this.player.x, grounded, event.reach)) this.hurtPlayer(event.damage, this.bossX);
        } else if (event.attack === 'rockfall') {
          this.dropRocks(event.damage);
        } else if (event.attack === 'charge') {
          this.tweens.killTweensOf(this.bossSprite);
          this.bossSprite.setAngle(0);
          this.charge = {
            from: this.bossX, to: this.chargeTarget, startedAt: time, durationMs: 460, damage: event.damage, hitDone: false,
          };
        } else if (event.attack === 'volley') {
          this.tweens.add({ targets: this.bossSprite, y: G + 6, duration: 120 });
          this.fireVolley(event.damage);
        } else {
          this.tweens.add({ targets: this.bossSprite, scaleX: this.bossScale, duration: 120 });
          this.startMistWave(event.damage);
        }
        break;
      case 'kneel':
        this.tweens.add({ targets: this.bossSprite, y: G + 40, angle: 4, duration: 260, ease: 'Quad.easeOut',
          onComplete: () => this.time.delayedCall(event.durationMs - 300, () => {
            this.tweens.add({ targets: this.bossSprite, y: G + 6, angle: 0, duration: 260 });
          }) });
        this.showHintOnce(-3, `${this.bossDef.name}跪下喘息了　・　趁現在`);
        break;
      case 'phase':
        this.telegraphAttack = null;
        this.bossCrack.clear();
        this.clearRocks();
        this.clearVolleyMarks();
        this.charge = null;
        this.tweens.killTweensOf(this.bossSprite);
        this.bossSprite.setPosition(this.bossX, G + 6).setAngle(0).setScale(this.bossScale);
        if (!this.reducedMotion) this.cameras.main.shake(900, 0.006);
        this.showMessage(event.phase === 2 ? this.night.boss.lines.phaseTwo : this.night.boss.lines.phaseThree, 2_200);
        if (event.phase === 3) this.bossSprite.setTint(0xd9a58a);
        break;
      case 'shellGrown':
        break;
      case 'shellBroken':
        this.sfx('shellBreak');
        this.burst(this.heartPoint().x, this.heartPoint().y, 0xffe9b8, 26);
        this.ring(this.heartPoint().x, this.heartPoint().y, 0xffe9b8, 160);
        this.telegraphAttack = null;
        this.bossCrack.clear();
        this.clearRocks();
        this.mistWave?.view.destroy();
        this.mistWave = null;
        this.tweens.killTweensOf(this.bossSprite);
        this.bossSprite.setPosition(this.bossX, G + 30).setAngle(6).setScale(this.bossScale);
        this.charge = null;
        this.clearVolleyMarks();
        this.showMessage(`夜殼碎裂　・　${this.bossDef.name}動彈不得，傷害加倍`, 1_800);
        this.time.delayedCall(COMBAT_FEEL.shellBreakStaggerMs, () => {
          if (this.boss.mode !== 'defeated') this.tweens.add({ targets: this.bossSprite, y: G + 6, angle: 0, duration: 300 });
        });
        break;
      case 'defeated':
        this.defeatBoss();
        break;
      default:
        break;
    }
  }

  private hitBoss(damage: number, now: number) {
    const result = damageNightBoss(this.bossDef, this.boss, damage, now);
    this.boss = result.state;
    if (result.blockedByShell) {
      this.ring(this.heartPoint().x, this.heartPoint().y, 0x8fb2c4, 60);
      this.showHintOnce(-4, '夜殼擋住了攻擊　・　舉燈照它');
      return;
    }
    if (result.dealt > 0) {
      this.bossSprite.setTintFill(0xfff4e0);
      this.time.delayedCall(60, () => {
        if (this.boss.phase === 3) this.bossSprite.setTint(0xd9a58a);
        else this.bossSprite.clearTint();
      });
      this.damageNumber(this.bossX + Phaser.Math.Between(-60, 60), G - 340, result.dealt);
      this.burst(this.player.x + this.facing * 70, this.player.y - 60, 0xffd98f, 6);
    }
    result.events.forEach((event) => this.onBossEvent(event, now));
  }

  private drawBossTelegraph(time: number) {
    this.bossCrack.clear();
    if (!this.telegraphAttack) return;
    const progress = Phaser.Math.Clamp((time - this.telegraphStartedAt) / Math.max(1, this.telegraphEndsAt - this.telegraphStartedAt), 0, 1);
    if (this.telegraphAttack === 'slam') {
      // 地面裂紋光：從守像腳下往兩側亮開，範圍就是拳擊的範圍
      const reach = this.slamReach() * progress;
      this.bossCrack.lineStyle(4, 0xffb366, 0.35 + progress * 0.6);
      for (let side = -1; side <= 1; side += 2) {
        let x = this.bossX;
        let y = G + 4;
        this.bossCrack.beginPath();
        this.bossCrack.moveTo(x, y);
        for (let i = 1; i <= 8; i += 1) {
          x = this.bossX + side * (reach * i) / 8;
          y = G + 4 + ((i % 2) * 6 - 3);
          this.bossCrack.lineTo(x, y);
        }
        this.bossCrack.strokePath();
      }
      this.bossCrack.fillStyle(0xffb366, 0.12 * progress);
      this.bossCrack.fillRect(this.bossX - this.slamReach(), G - 40, this.slamReach() * 2, 40);
    } else if (this.telegraphAttack === 'charge') {
      const left = Math.min(this.bossX, this.chargeTarget);
      const right = Math.max(this.bossX, this.chargeTarget);
      this.bossCrack.fillStyle(this.night.palette.attack, 0.08 + progress * 0.22);
      this.bossCrack.fillRect(left, G - 70, right - left, 70);
      this.bossCrack.lineStyle(3, 0xffb366, 0.3 + progress * 0.6);
      this.bossCrack.lineBetween(left, G - 2, right, G - 2);
    } else if (this.telegraphAttack === 'mistWave') {
      this.bossCrack.fillStyle(this.night.palette.attack, 0.1 + progress * 0.25);
      this.bossCrack.fillEllipse(this.bossX, G - 30, 200 + progress * 260, 70);
    }
  }

  private spawnRocks(count: number) {
    this.clearRocks();
    const xs = [this.player.x];
    for (let i = 1; i < count; i += 1) {
      xs.push(Phaser.Math.Between(this.night.arenaLeft + 80, this.night.arenaRight - 120));
    }
    xs.forEach((x) => {
      const clamped = Phaser.Math.Clamp(x, this.night.arenaLeft + 60, this.night.arenaRight - 60);
      const shadow = this.add.ellipse(clamped, G + 2, 20, 8, 0x000000, 0.25).setDepth(6);
      this.tweens.add({ targets: shadow, width: 90, height: 18, fillAlpha: 0.6, duration: bossWindupMs(this.bossDef, 'rockfall', this.boss.phase) });
      this.rocks.push({ x: clamped, shadow, stone: null });
    });
  }

  private dropRocks(damage: number) {
    this.rocks.forEach((rock) => {
      const stone = this.add.image(rock.x, -60, 'n1-rock').setDepth(9).setAngle(Phaser.Math.Between(0, 90))
        .setTint(this.night.palette.attack);
      rock.stone = stone;
      this.tweens.add({
        targets: stone, y: G - 22, duration: 240, ease: 'Quad.easeIn',
        onComplete: () => {
          this.burst(rock.x, G - 10, 0x9a978c, 8);
          if (Math.abs(this.player.x - rock.x) < 52 && this.player.y > G - 220) this.hurtPlayer(damage, rock.x);
          this.tweens.add({ targets: [stone, rock.shadow], alpha: 0, duration: 380, delay: 200,
            onComplete: () => { stone.destroy(); rock.shadow.destroy(); } });
        },
      });
    });
    this.rocks = [];
  }

  private clearRocks() {
    this.rocks.forEach((rock) => { rock.shadow.destroy(); rock.stone?.destroy(); });
    this.rocks = [];
  }

  /** 衝撞：守像從一側衝到另一側，跳起來或閃避的無敵時間可以躲過 */
  private updateCharge(time: number) {
    const charge = this.charge;
    if (!charge) return;
    const t = Phaser.Math.Clamp((time - charge.startedAt) / charge.durationMs, 0, 1);
    const previous = this.bossX;
    this.bossX = Phaser.Math.Linear(charge.from, charge.to, t * t);
    this.bossSprite.setX(this.bossX);
    if (Math.floor(time / 50) % 2 === 0) this.dust(this.bossX, G);
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const height = G - body.bottom;
    if (!charge.hitDone && chargeHits(previous, this.bossX, this.player.x, height) && time >= this.invulnerableUntil) {
      charge.hitDone = true;
      this.hurtPlayer(charge.damage, previous);
    }
    if (t >= 1) {
      this.charge = null;
      if (!this.reducedMotion) this.cameras.main.shake(200, 0.005);
      this.burst(this.bossX, G - 30, this.night.palette.attack, 12);
    }
  }

  /** 彈幕：地上先亮出落點，再從頭目身上拋過去 */
  private spawnVolleyMarks(count: number) {
    this.clearVolleyMarks();
    volleyTargets(count, this.player.x, this.night.arenaLeft, this.night.arenaRight).forEach((x) => {
      const view = this.add.ellipse(x, G + 2, 16, 6, this.night.palette.attack, 0.2).setDepth(6);
      this.tweens.add({ targets: view, width: 96, height: 18, fillAlpha: 0.65, duration: 500 });
      this.volleyMarks.push({ x, view });
    });
  }

  private fireVolley(damage: number) {
    const marks = this.volleyMarks;
    this.volleyMarks = [];
    marks.forEach((mark, index) => {
      const shot = this.add.image(this.bossX, G - 220, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD)
        .setTint(this.night.palette.attack).setScale(0.3).setDepth(9);
      const fromX = this.bossX;
      const state = { t: 0 };
      this.tweens.add({
        targets: state, t: 1, duration: 520, delay: index * 70, ease: 'Linear',
        onUpdate: () => {
          shot.x = Phaser.Math.Linear(fromX, mark.x, state.t);
          shot.y = Phaser.Math.Linear(G - 220, G - 20, state.t) - Math.sin(state.t * Math.PI) * 180;
        },
        onComplete: () => {
          this.burst(mark.x, G - 12, this.night.palette.attack, 8);
          if (Math.abs(this.player.x - mark.x) < 50 && this.player.y > G - 200) this.hurtPlayer(damage, mark.x);
          shot.destroy();
          this.tweens.add({ targets: mark.view, alpha: 0, duration: 260, onComplete: () => mark.view.destroy() });
        },
      });
    });
  }

  private clearVolleyMarks() {
    this.volleyMarks.forEach((mark) => mark.view.destroy());
    this.volleyMarks = [];
  }

  private updateRocks(_time: number) {
    // 落石由補間動畫處理；保留這個方法讓之後加更多落石樣式
  }

  private startMistWave(damage: number) {
    this.mistWave?.view.destroy();
    const view = this.add.graphics().setDepth(9);
    this.mistWave = { left: this.bossX - 60, right: this.bossX + 60, hitDone: false, view, damage };
  }

  private updateMistWave(delta: number) {
    const wave = this.mistWave;
    if (!wave) return;
    const step = 640 * (delta / 1_000);
    wave.left -= step;
    wave.right += step;
    wave.view.clear();
    [wave.left, wave.right].forEach((x) => {
      wave.view.fillStyle(this.night.palette.attack, 0.45);
      wave.view.fillEllipse(x, G - 34, 70, 72);
      wave.view.fillStyle(0xe8f4f1, 0.6);
      wave.view.fillEllipse(x, G - 26, 40, 46);
    });
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const low = body.bottom > G - 70;
    if (!wave.hitDone && low && (Math.abs(this.player.x - wave.left) < 34 || Math.abs(this.player.x - wave.right) < 34)) {
      if (this.now >= this.invulnerableUntil) {
        wave.hitDone = true;
        this.hurtPlayer(wave.damage, this.bossX);
      }
    }
    if (wave.left < this.night.arenaLeft - 80 && wave.right > this.night.arenaRight + 80) {
      wave.view.destroy();
      this.mistWave = null;
    }
  }

  private drawBossHeart(time: number) {
    const g = this.bossHeart;
    g.clear();
    if (this.boss.mode === 'defeated' || this.boss.mode === 'dormant') return;
    const { x, y } = this.heartPoint();
    if (this.boss.shellIntact) {
      g.fillStyle(0x15202a, 0.85);
      g.fillCircle(x, y, 44);
      g.lineStyle(3, 0x8fb2c4, 0.9);
      g.strokeCircle(x, y, 44);
      for (let i = 0; i < 6; i += 1) {
        const angle = (Math.PI * 2 * i) / 6 + time / 2_000;
        g.lineBetween(x + Math.cos(angle) * 20, y + Math.sin(angle) * 20, x + Math.cos(angle) * 44, y + Math.sin(angle) * 44);
      }
      const progress = this.boss.shellExposureMs / this.bossDef.shellBreakMs;
      if (progress > 0) {
        g.lineStyle(5, 0xffe2a0, 1);
        g.beginPath();
        g.arc(x, y, 54, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * progress);
        g.strokePath();
      }
    } else {
      const pulse = 0.5 + Math.sin(time / 160) * 0.2;
      g.fillStyle(this.boss.phase === 3 ? 0xff9a66 : 0xf1c66d, time < this.boss.vulnerableUntil ? 0.9 : pulse * 0.6);
      g.fillCircle(x, y, 16);
    }
  }

  private drawBossBar() {
    const g = this.bossBar;
    g.clear();
    if (!g.visible) return;
    const width = 640;
    const x = (GAME_WIDTH - width) / 2;
    const y = GAME_HEIGHT - 40;
    const ratio = this.boss.health / this.bossDef.maxHealth;
    g.fillStyle(0x05080c, 0.7);
    g.fillRoundedRect(x - 6, y - 6, width + 12, 18, 6);
    g.fillStyle(0x6d2f2a, 1);
    g.fillRect(x, y, width * ratio, 6);
    g.fillStyle(0xd88a6a, 1);
    g.fillRect(x, y, width * ratio, 3);
    g.lineStyle(1, 0xc6a568, 0.7);
    [this.bossDef.phaseTwoAt, this.bossDef.phaseThreeAt].forEach((mark) => g.lineBetween(x + width * mark, y - 3, x + width * mark, y + 9));
    g.strokeRect(x, y, width, 6);
  }

  private defeatBoss() {
    this.resolved = true;
    this.telegraphAttack = null;
    this.bossCrack.clear();
    this.clearRocks();
    this.mistWave?.view.destroy();
    this.mistWave = null;
    this.bossBar.setVisible(false);
    this.bossName.setVisible(false);
    this.bossHeart.clear();
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    body.setVelocityX(0);
    this.tweens.killTweensOf(this.bossSprite);
    if (!this.reducedMotion) this.cameras.main.shake(1_200, 0.006);
    this.sfx('bossDown');
    this.tweens.add({ targets: this.bossSprite, alpha: 0, y: G + 120, angle: 8, duration: 1_600, ease: 'Quad.easeIn' });
    this.burst(this.bossX, G - 160, 0xb6ab92, 40);

    this.charge = null;
    this.clearVolleyMarks();
    this.bossSprite.setX(this.bossX);
    const night = this.night;
    // 第一夜的篇章《石門之息》同時解鎖 Q 技能
    if (night.chapterId === STONE_GATE_CHAPTER_ID) this.profile = unlockQSkill(this.profile);
    const settled = { ...settleSand(this.run), lostSand: undefined };
    const result = completeNight(settled, this.profile, night.index, this.health, night.reward, night.chapterId);
    this.time.delayedCall(1_400, () => {
      this.tweens.add({ targets: this.stoneGateGlow, alpha: 1, duration: 1_600 });
      this.cameras.main.flash(500, 255, 230, 180);
      const lines = [...night.boss.lines.ending];
      if (result.reward > 0) lines.push(`星沙 +${result.reward}`);
      if (night.reward) {
        lines.push(ABILITIES[night.reward].hint);
        this.time.delayedCall(300, () => this.sfx('ability'));
      }
      this.speak(lines, 2_700, () => this.finishNight(result.run, result.profile, result.journeyComplete));
    });
  }

  private finishNight(run: AdventureRun, profile: AdventureProfile, journeyComplete: boolean) {
    this.run = run;
    this.profile = profile;
    saveAdventureProfile(profile);
    this.registry.set('adventureProfile', profile);
    this.registry.set('adventureRun', run);
    this.cameras.main.fadeOut(900, 5, 8, 12);
    if (journeyComplete) {
      clearAdventureCheckpoint();
      this.time.delayedCall(950, () => this.scene.start('RunSummaryScene'));
      return;
    }
    saveAdventureCheckpoint(run, profile);
    this.time.delayedCall(950, () => this.scene.restart());
  }

  // ───────────────────────── 畫面效果 ─────────────────────────

  private playerBox() {
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    return new Phaser.Geom.Rectangle(body.x, body.y, body.width, body.height);
  }

  private drawDarkness() {
    const camera = this.cameras.main;
    this.darkness.clear();
    this.darkness.fill(0x03060a, this.night.palette.darkness);
    const lantern = this.lanternPoint();
    const radius = lanternLightRadius(this.energy, this.raised) * 1.25;
    this.lightBrush.setScale(radius / 128);
    this.darkness.erase(this.lightBrush, lantern.x - camera.scrollX, lantern.y - camera.scrollY);
    this.night.lamps.forEach((stand) => {
      if (!this.litLamps.has(stand.id)) return;
      const sx = stand.x - camera.scrollX;
      if (sx < -300 || sx > GAME_WIDTH + 300) return;
      this.lightBrush.setScale(2.1);
      this.darkness.erase(this.lightBrush, sx, G - 130 - camera.scrollY);
    });
    if (this.stoneGateGlow.alpha > 0.05) {
      this.lightBrush.setScale(4 * this.stoneGateGlow.alpha);
      this.darkness.erase(this.lightBrush, this.night.exitX - camera.scrollX, G - 170 - camera.scrollY);
    }
    if (this.telegraphAttack === 'slam') {
      this.lightBrush.setScale(2.4);
      this.darkness.erase(this.lightBrush, this.bossX - camera.scrollX, G - camera.scrollY);
    }
  }

  private drawHud() {
    const g = this.hud;
    g.clear();
    // 蠟燭＝生命（每根 20；燈身升級後多一根短蠟燭）
    const candles = Math.ceil(this.maxHealth / 20);
    for (let i = 0; i < candles; i += 1) {
      const x = 34 + i * 26;
      const capacity = Math.min(20, this.maxHealth - i * 20);
      const fill = Phaser.Math.Clamp((this.health - i * 20) / capacity, 0, 1);
      const top = 40 + 30 * (1 - capacity / 20);
      g.fillStyle(0x2a2622, 0.9);
      g.fillRoundedRect(x - 6, top, 12, 70 - top, 3);
      g.fillStyle(0xe9dcc0, 0.95);
      g.fillRoundedRect(x - 6, 40 + 30 * (1 - fill), 12, 30 * fill, 3);
      if (fill > 0) {
        g.fillStyle(0xffc36b, 0.95);
        g.fillEllipse(x, 34 + 30 * (1 - fill), 7, 12);
      }
    }
    // 燈火
    const ratio = this.energy / this.maxEnergy;
    g.fillStyle(0x05080c, 0.65);
    const barWidth = 160 * (this.maxEnergy / BASE_ENERGY);
    g.fillRoundedRect(26, 80, barWidth + 4, 10, 4);
    g.fillStyle(this.raised ? 0xffe2a0 : COLORS.energy, 1);
    g.fillRoundedRect(28, 82, barWidth * ratio, 6, 3);
    // 星沙
    g.fillStyle(COLORS.energy, 0.96);
    g.fillPoints([
      { x: 40, y: 96 }, { x: 43, y: 102 }, { x: 49, y: 104 }, { x: 43, y: 106 },
      { x: 40, y: 112 }, { x: 37, y: 106 }, { x: 31, y: 104 }, { x: 37, y: 102 },
    ], true);
    this.sandText.setText(`${this.profile.starSand}`);
  }

  private spawnAfterimage() {
    if (this.catRig) {
      catRigGhost(this, this.catRig, 9);
      return;
    }
    const ghost = this.add.image(this.player.x, this.player.y, 'white-cat-clean', 2).setOrigin(0.5, 1)
      .setScale(HERO_SCALE).setFlipX(this.facing < 0).setDepth(9).setTint(0xf1c66d).setAlpha(0.4)
      .setBlendMode(Phaser.BlendModes.ADD);
    this.tweens.add({ targets: ghost, alpha: 0, duration: 220, onComplete: () => ghost.destroy() });
  }

  private dust(x: number, y: number) {
    this.burst(x, y - 4, 0xb8b2a0, 6, 60);
  }

  private burst(x: number, y: number, tint: number, count: number, speed = 180) {
    const emitter = this.add.particles(x, y, 'n1-dot', {
      speed: { min: speed * 0.3, max: speed }, angle: { min: 0, max: 360 }, lifespan: { min: 260, max: 520 },
      scale: { start: 0.9, end: 0 }, tint, blendMode: 'ADD', emitting: false,
    }).setDepth(13);
    emitter.explode(count);
    this.time.delayedCall(700, () => emitter.destroy());
  }

  private ring(x: number, y: number, color: number, radius = 60) {
    const circle = this.add.circle(x, y, 8).setStrokeStyle(3, color, 0.9).setDepth(13).setBlendMode(Phaser.BlendModes.ADD);
    this.tweens.add({ targets: circle, radius, alpha: 0, duration: 360, onComplete: () => circle.destroy() });
  }

  private damageNumber(x: number, y: number, amount: number) {
    if (amount <= 0) return;
    const text = addText(this, x, y, `${amount}`, amount >= 20 ? 22 : 17, amount >= 20 ? '#ffd27a' : '#f3e7d1', {
      fontFamily: SERIF, shadow: { color: '#05080c', blur: 6, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5).setDepth(14);
    this.tweens.add({ targets: text, y: y - 40, alpha: 0, duration: 650, ease: 'Quad.easeOut', onComplete: () => text.destroy() });
  }
}
