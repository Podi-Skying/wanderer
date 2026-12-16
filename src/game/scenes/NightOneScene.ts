import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { ACTION_RULES, canJumpFromGroundGrace, COMBAT_FEEL, cutJumpVelocity, hasBufferedJump } from '../data/actionTuning';
import {
  BOSS_LINES, ENEMY_SPAWNS, GROUND_SEGMENTS, LAMP_STANDS, LEDGES, MOTH, MOTH_SPAWNS, NIGHT_ONE, THORN_CYCLE, THORN_ROWS,
  thornsOut, TUTORIAL_HINTS, VEILED_PLATFORMS, veiledPlatformSolid, type EnemySpawn, type LampStandDefinition,
} from '../data/nightOneLevel';
import { lanternLightRadius } from '../systems/actionCombat';
import {
  advanceAdventure, collectStarSand, createAdventureRun, loadAdventureProfile, recordEncounterVictory,
  saveAdventureCheckpoint, saveAdventureProfile, STONE_GATE_CHAPTER_ID, unlockQSkill, unlockStoryChapter,
  type AdventureProfile, type AdventureRun,
} from '../systems/adventure';
import {
  createEnemyBrain, damageEnemyBrain, exposeShell, stepEnemy, stepMoth, type EnemyBrain, type MothState,
} from '../systems/enemyBrain';
import {
  advanceCombo, cancelCombo, comboDamageFor, createComboState, isFinisher, markHitResolved, pressAttack, type ComboState,
} from '../systems/meleeCombo';
import {
  awakenBoss, createStoneGateBoss, damageBoss, exposeBossShell, slamHits, stepBoss, STONE_GATE,
  type BossAttack, type BossEvent, type BossState,
} from '../systems/stoneGateBoss';
import { addText, COLORS, SERIF } from '../ui/draw';

/**
 * 第 1 夜垂直切片：霧林邊境 → 石門守像。
 * 一個連續的橫向關卡，取代原本「一場景一隻敵人」的第 1 夜。
 * 第 2 夜之後仍交給 ActionAdventureScene。
 */

const G = NIGHT_ONE.groundTop;
const HERO_SCALE = 0.22;
const BOSS_SCALE = 360 / 512;
const DASH_SPEED = COMBAT_FEEL.dashDistancePx / (COMBAT_FEEL.dashDurationMs / 1_000);
const MAX_HEALTH = ACTION_RULES.maxPlayerHealth;
const MAX_ENERGY = ACTION_RULES.maxLanternEnergy;

type KeyName = 'A' | 'D' | 'LEFT' | 'RIGHT' | 'SPACE' | 'W' | 'UP' | 'X' | 'J' | 'C' | 'K' | 'V' | 'L' | 'SHIFT' | 'Q' | 'E';
type KeyMap = Record<KeyName, Phaser.Input.Keyboard.Key>;
type PadButtons = { jump: boolean; dash: boolean; melee: boolean; starfire: boolean; skill: boolean; interact: boolean; pause: boolean; raise: boolean };

interface EnemyActor {
  spawn: EnemySpawn;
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
}

export class NightOneScene extends Phaser.Scene {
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

  private health: number = MAX_HEALTH;
  private energy: number = MAX_ENERGY;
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
  private nextStarfireAt = 0;
  private nextSkillAt = 0;
  private lastSafeX: number = NIGHT_ONE.heroStartX;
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

  private boss: BossState = createStoneGateBoss();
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

  private hud!: Phaser.GameObjects.Graphics;
  private sandText!: Phaser.GameObjects.Text;
  private messageText!: Phaser.GameObjects.Text;
  private hintText!: Phaser.GameObjects.Text;
  private promptText!: Phaser.GameObjects.Text;
  private pausePanel!: Phaser.GameObjects.Container;

  constructor() {
    super('NightOneScene');
  }

  create() {
    this.resetFields();
    this.run = (this.registry.get('adventureRun') as AdventureRun | undefined) ?? createAdventureRun();
    this.profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined) ?? loadAdventureProfile();
    this.health = Phaser.Math.Clamp(this.run.playerHealth || MAX_HEALTH, 1, MAX_HEALTH);
    this.energy = Phaser.Math.Clamp(this.run.checkpoint?.lanternEnergy ?? MAX_ENERGY, 0, MAX_ENERGY);
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    this.physics.world.setBounds(0, 0, NIGHT_ONE.width, GAME_HEIGHT + 400);

    this.createTextures();
    this.createBackground();
    this.createLevel();
    this.createLampStands();
    this.createEnemies();
    this.createBoss();
    this.createPlayer();
    this.createDarkness();
    this.createHud();
    this.createPausePanel();
    this.bindInput();

    const spawnLamp = this.spawnLamp();
    if (spawnLamp) {
      this.player.setPosition(spawnLamp.x + 40, G);
      this.lastSafeX = spawnLamp.x + 40;
      this.currentLamp = spawnLamp;
      this.litLamps.add(spawnLamp.id);
      this.lampsSpoken.add(spawnLamp.id);
      LAMP_STANDS.filter((stand) => stand.x <= spawnLamp.x).forEach((stand) => {
        this.litLamps.add(stand.id);
        this.lampsSpoken.add(stand.id);
      });
      this.refreshLampViews();
      this.hintsShown = new Set(TUTORIAL_HINTS.map((_, index) => index).filter((index) => TUTORIAL_HINTS[index].x < spawnLamp.x));
    }

    this.cameras.main.setBounds(0, 0, NIGHT_ONE.width, GAME_HEIGHT);
    this.cameras.main.startFollow(this.player, true, 0.09, 0.08);
    this.cameras.main.setFollowOffset(-120, 40);
    this.cameras.main.fadeIn(500, 5, 8, 12);
    this.showMessage(spawnLamp ? `${spawnLamp.name}　・　燈火帶你回來了` : '第一夜　霧林邊境', 2_600);
  }

  private resetFields() {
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
    this.boss = createStoneGateBoss();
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
    this.lastSafeX = NIGHT_ONE.heroStartX;
    this.raised = false;
    this.lastRaisedAt = Number.NEGATIVE_INFINITY;
    this.paused = false;
    this.resolved = false;
  }

  /** 從存檔的燈臺位置決定出生點；第 1 夜頭目關直接從石門前燈臺開始 */
  private spawnLamp(): LampStandDefinition | null {
    const checkpointX = this.run.checkpoint?.x;
    const saved = LAMP_STANDS.find((stand) => stand.x === checkpointX);
    if (saved) return saved;
    if (this.run.stageIndex === 1) return LAMP_STANDS[LAMP_STANDS.length - 1];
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
    this.add.rectangle(0, 0, GAME_WIDTH, GAME_HEIGHT, 0x0b1418).setOrigin(0).setScrollFactor(0).setDepth(-20);
    const farKey = this.textures.exists('n1-far') ? 'n1-far' : 'mist-far';
    const midKey = this.textures.exists('n1-mid') ? 'n1-mid' : 'mist-mid';
    this.farLayer = this.add.tileSprite(0, 0, GAME_WIDTH, GAME_HEIGHT, farKey).setOrigin(0).setScrollFactor(0).setDepth(-19);
    this.midLayer = this.add.tileSprite(0, 0, GAME_WIDTH, GAME_HEIGHT, midKey).setOrigin(0).setScrollFactor(0).setDepth(-18);
    this.midLayer.setAlpha(0.92);
    for (let i = 0; i < 2; i += 1) {
      const fog = this.add.tileSprite(0, 330 + i * 150, GAME_WIDTH, 260, 'n1-mist')
        .setOrigin(0).setScrollFactor(0).setDepth(-17 + i * 30).setAlpha(i === 0 ? 0.32 : 0.18)
        .setTileScale(4, 1.2);
      this.fogLayers.push(fog);
    }
    this.fgLayer = this.add.tileSprite(0, 0, GAME_WIDTH, GAME_HEIGHT, 'mist-fg').setOrigin(0).setScrollFactor(0).setDepth(40);
    this.fgLayer.setAlpha(0.82);

    // 飄浮的燈塵
    this.add.particles(0, 0, 'n1-dot', {
      x: { min: 0, max: GAME_WIDTH }, y: { min: 80, max: GAME_HEIGHT - 60 },
      lifespan: 6_000, speedX: { min: -8, max: 10 }, speedY: { min: -14, max: -4 },
      scale: { start: 0.5, end: 0 }, alpha: { start: 0.7, end: 0 }, frequency: 260, blendMode: 'ADD',
    }).setScrollFactor(0).setDepth(39);
  }

  private createLevel() {
    this.ground = this.physics.add.staticGroup();
    this.ledges = this.physics.add.staticGroup();
    this.veiled = this.physics.add.staticGroup();
    const art = this.add.graphics().setDepth(5);

    GROUND_SEGMENTS.forEach(({ from, to }) => {
      const width = to - from;
      const block = this.add.rectangle(from, G, width, 160, 0x000000, 0).setOrigin(0);
      this.physics.add.existing(block, true);
      this.ground.add(block);
      art.fillStyle(0x141c1c, 1);
      art.fillRect(from, G, width, GAME_HEIGHT - G + 40);
      art.fillStyle(0x24332e, 1);
      art.fillRect(from, G, width, 10);
      art.lineStyle(2, 0x6f8f74, 0.55);
      art.lineBetween(from, G + 1, to, G + 1);
      for (let x = from + 12; x < to - 8; x += 22) {
        const h = 6 + ((x * 37) % 11);
        art.lineStyle(1.5, 0x557563, 0.65);
        art.lineBetween(x, G + 2, x + 3, G - h);
      }
      art.fillStyle(0x0b1112, 1);
      art.fillRect(from, G + 60, width, GAME_HEIGHT);
    });

    LEDGES.forEach(({ x, y, width }) => {
      const block = this.add.rectangle(x, y, width, 18, 0x000000, 0).setOrigin(0);
      this.physics.add.existing(block, true);
      this.ledges.add(block);
      art.fillStyle(0x2c2a24, 1);
      art.fillRoundedRect(x, y, width, 18, 5);
      art.lineStyle(2, 0xa99062, 0.6);
      art.lineBetween(x + 6, y + 2, x + width - 6, y + 2);
    });

    VEILED_PLATFORMS.forEach(({ x, y, width }) => {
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

    THORN_ROWS.forEach(({ x, width }) => {
      const view = this.add.graphics().setDepth(6);
      view.setData('x', x).setData('width', width);
      this.thornViews.push(view);
    });

    // 斷路底下的沙文刻痕：提示這裡有東西
    const hint = this.add.graphics().setDepth(4);
    hint.lineStyle(1, 0xc6a568, 0.25);
    for (let i = 0; i < 6; i += 1) hint.strokeCircle(2_920, G + 40, 30 + i * 14);
  }

  private createLampStands() {
    LAMP_STANDS.forEach((stand) => {
      const view = this.add.image(stand.x, G, 'n1-lamp').setOrigin(0.5, 1).setDepth(6);
      this.lampViews.set(stand.id, view);
      const glow = this.add.image(stand.x, G - 128, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD)
        .setDepth(6).setScale(0.6).setAlpha(0);
      glow.setName(`${stand.id}-glow`);
    });
  }

  private refreshLampViews() {
    LAMP_STANDS.forEach((stand) => {
      const glow = this.children.getByName(`${stand.id}-glow`) as Phaser.GameObjects.Image | null;
      glow?.setAlpha(this.litLamps.has(stand.id) ? 0.95 : 0);
    });
  }

  private createEnemies() {
    ENEMY_SPAWNS.forEach((spawn) => {
      const sprite = this.add.image(spawn.x, G, 'fog-straw-doll-model').setOrigin(0.5, 0.97).setDepth(7);
      const baseScale = (160 / 512) * spawn.scale;
      sprite.setScale(baseScale);
      if (spawn.archetype.shelled) sprite.setTint(0x9fb0b4);
      const shell = this.add.graphics().setDepth(8);
      const glint = this.add.image(spawn.x, G - 140, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD)
        .setDepth(9).setScale(0.18).setAlpha(0);
      this.enemies.push({
        spawn, brain: createEnemyBrain(spawn.archetype), sprite, shell, glint, x: spawn.x, baseScale, pushVelocity: 0,
      });
    });
    MOTH_SPAWNS.forEach(({ x, y }) => {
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
    this.stoneGateGlow = this.add.image(NIGHT_ONE.stoneGateX, G - 170, 'n1-glow').setBlendMode(Phaser.BlendModes.ADD)
      .setDepth(4).setScale(2.2).setAlpha(0);
    const gate = this.add.graphics().setDepth(4);
    gate.fillStyle(0x2c3233, 1);
    gate.fillRect(NIGHT_ONE.stoneGateX - 110, G - 360, 40, 360);
    gate.fillRect(NIGHT_ONE.stoneGateX + 70, G - 360, 40, 360);
    gate.fillRect(NIGHT_ONE.stoneGateX - 130, G - 390, 260, 40);
    gate.lineStyle(2, 0xc6a568, 0.35);
    gate.strokeRect(NIGHT_ONE.stoneGateX - 70, G - 350, 140, 350);

    this.bossCrack = this.add.graphics().setDepth(6).setBlendMode(Phaser.BlendModes.ADD);
    this.bossSprite = this.add.image(NIGHT_ONE.bossX, G + 6, 'stone-gate-sentinel-model').setOrigin(0.5, 1)
      .setDepth(7).setScale(BOSS_SCALE).setTint(0x8a9190);
    this.bossHeart = this.add.graphics().setDepth(8);
    this.arenaWall = this.add.graphics().setDepth(7).setVisible(false);
    this.arenaWall.fillStyle(0x1c2224, 1);
    this.arenaWall.fillRect(NIGHT_ONE.arenaLeft - 30, G - 420, 40, 420);
    this.arenaWall.lineStyle(2, 0xc6a568, 0.5);
    this.arenaWall.strokeRect(NIGHT_ONE.arenaLeft - 30, G - 420, 40, 420);
  }

  private createPlayer() {
    this.player = this.physics.add.sprite(NIGHT_ONE.heroStartX, G, 'white-cat-clean', 0)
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
      veiledPlatformSolid(this.raised, this.lastRaisedAt, this.time.now) && oneWay(playerObject, platformObject));

    if (!this.anims.exists('n1-cat-run')) {
      this.anims.create({
        key: 'n1-cat-run',
        frames: [{ key: 'white-cat-clean', frame: 1 }, { key: 'white-cat-clean', frame: 2 }],
        frameRate: 9, repeat: -1,
      });
    }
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
    this.bossName = addText(this, GAME_WIDTH / 2, GAME_HEIGHT - 58, '石門守像', 16, '#e9dcc0', { fontFamily: SERIF })
      .setOrigin(0.5).setScrollFactor(0).setDepth(100).setVisible(false);
  }

  private createPausePanel() {
    const shade = this.add.rectangle(0, 0, GAME_WIDTH, GAME_HEIGHT, 0x05080c, 0.72).setOrigin(0);
    const title = addText(this, GAME_WIDTH / 2, 260, '暫停', 30, '#f1e7d0', { fontFamily: SERIF }).setOrigin(0.5);
    const help = addText(this, GAME_WIDTH / 2, 360, [
      'A / D 移動　Space 跳躍（可二段跳）　Shift 閃避',
      'X 提燈斬（三段連擊）　C 星火　按住 V 舉燈　E 燈臺',
      'Esc 繼續　・　M 回主選單',
    ].join('\n'), 16, '#cfc5b1', { fontFamily: SERIF, align: 'center', lineSpacing: 12 }).setOrigin(0.5);
    this.pausePanel = this.add.container(0, 0, [shade, title, help]).setScrollFactor(0).setDepth(200).setVisible(false);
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
    if (event.code === 'Escape' && !this.resolved) {
      this.togglePause();
      return;
    }
    if (this.paused) {
      if (event.code === 'KeyM') this.scene.start('MenuScene');
      return;
    }
    if (this.resolved) return;
    switch (event.code) {
      case 'Space': case 'KeyW': case 'ArrowUp':
        this.jumpBufferedAt = this.time.now;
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
    if (this.time.now >= this.dashUntil) body.setVelocityY(cutJumpVelocity(body.velocity.y));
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
    if (this.paused) this.physics.world.pause();
    else this.physics.world.resume();
  }

  // ───────────────────────── 主迴圈 ─────────────────────────

  update(time: number, delta: number) {
    const pad = this.readPad();
    if (pad.pressed.pause && !this.resolved) this.togglePause();
    this.updateBackground(time);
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
      if (this.isOverGround(this.player.x)) this.lastSafeX = this.player.x;
    }

    const left = this.keys.A.isDown || this.keys.LEFT.isDown || stickX < -0.3;
    const right = this.keys.D.isDown || this.keys.RIGHT.isDown || stickX > 0.3;
    const input = (right ? 1 : 0) - (left ? 1 : 0);

    // 舉燈：持續消耗燈火
    const wantsRaise = (this.keys.V.isDown || padRaise) && this.energy > 0;
    if (wantsRaise) {
      this.energy = Math.max(0, this.energy - ACTION_RULES.lanternHoldDrainPerSecond * (delta / 1_000));
      this.lastRaisedAt = time;
    } else {
      this.energy = Math.min(MAX_ENERGY, this.energy + ACTION_RULES.lanternRegenPerSecond * 0.35 * (delta / 1_000));
    }
    if (wantsRaise && !this.raised) this.showHintOnce(-1, '');
    this.raised = wantsRaise;

    const dashing = time < this.dashUntil;
    if (dashing) {
      body.setAllowGravity(false);
      body.setVelocity(this.dashDirection * DASH_SPEED, 0);
      if (Math.floor(time / 40) % 2 === 0) this.spawnAfterimage();
    } else {
      body.setAllowGravity(true);
      if (time < this.hurtUntil) {
        // 受傷擊退中不接受方向鍵
      } else {
        const attacking = this.combo.phase === 'windup' || this.combo.phase === 'active';
        const speed = attacking && grounded ? ACTION_RULES.walkSpeed * 0.25 : ACTION_RULES.walkSpeed;
        body.setVelocityX(input * speed);
        if (input !== 0 && !attacking) this.facing = input;
      }

      if (hasBufferedJump(this.jumpBufferedAt, time)) {
        if (canJumpFromGroundGrace(grounded, this.lastGroundedAt, time) && this.jumpCount === 0) {
          body.setVelocityY(ACTION_RULES.jumpVelocity);
          this.jumpCount = 1;
          this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
          this.dust(this.player.x, G);
        } else if (this.jumpCount < 2 && !grounded) {
          body.setVelocityY(ACTION_RULES.doubleJumpVelocity);
          this.jumpCount = 2;
          this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
          this.ring(this.player.x, this.player.y - 20, 0xf1c66d);
        }
      }
    }

    // 掉進坑：扣血，回到最後站穩的地方
    if (this.player.y > GAME_HEIGHT + 120) {
      this.player.setPosition(this.lastSafeX - this.facing * 40, G - 4);
      body.setVelocity(0, 0);
      this.hurtPlayer(ACTION_RULES.fallDamage, 0, true);
    }
    if (this.arenaLocked && this.player.x < NIGHT_ONE.arenaLeft + 20) {
      this.player.x = NIGHT_ONE.arenaLeft + 20;
      body.setVelocityX(Math.max(0, body.velocity.x));
    }
    this.player.x = Phaser.Math.Clamp(this.player.x, 20, NIGHT_ONE.width - 20);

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

    const radius = lanternLightRadius(this.energy, this.raised);
    const lanternX = this.player.x + this.facing * 26;
    const lanternY = this.player.y - (this.raised ? 112 : 58);
    this.lanternGlow.setPosition(lanternX, lanternY).setScale((radius / 128) * 0.9)
      .setAlpha(0.42 + Math.sin(time / 180) * 0.04 + (this.raised ? 0.18 : 0));

    this.veiledViews.forEach((view) => {
      const solid = veiledPlatformSolid(this.raised, this.lastRaisedAt, time);
      const fading = !this.raised && solid ? 0.35 + 0.65 * (1 - (time - this.lastRaisedAt) / COMBAT_FEEL.veiledPlatformLingerMs) : 1;
      view.setAlpha(solid ? fading : 0.05);
    });
  }

  private isOverGround(x: number) {
    return GROUND_SEGMENTS.some(({ from, to }) => x > from + 30 && x < to - 30);
  }

  private lanternPoint() {
    return { x: this.player.x + this.facing * 26, y: this.player.y - (this.raised ? 112 : 58) };
  }

  private tryDash() {
    const now = this.time.now;
    if (this.resolved || now < this.nextDashAt || now < this.hurtUntil) return;
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const grounded = body.blocked.down || body.touching.down;
    if (!grounded && this.airDashUsed) return;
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
  }

  private tryAttack() {
    if (this.resolved || this.time.now < this.hurtUntil || this.time.now < this.dashUntil) return;
    const result = pressAttack(this.combo, this.time.now);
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
      this.pose(4, COMBAT_FEEL.comboWindupMs + COMBAT_FEEL.comboActiveMs + 120);
      const body = this.player.body as Phaser.Physics.Arcade.Body;
      body.setVelocityX(this.facing * (isFinisher(step) ? 220 : 120));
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
    const now = this.time.now;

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
      this.combo = markHitResolved(this.combo);
      this.energy = Math.min(MAX_ENERGY, this.energy + ACTION_RULES.lanternEnergyOnHit);
      this.hitStop(isFinisher(step) ? COMBAT_FEEL.finisherHitStopMs : COMBAT_FEEL.hitStopMs);
      this.player.x -= this.facing * COMBAT_FEEL.playerRecoilPx;
      if (!this.reducedMotion) this.cameras.main.shake(isFinisher(step) ? 120 : 70, isFinisher(step) ? 0.004 : 0.0022);
    }
  }

  private tryStarfire() {
    const now = this.time.now;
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
          this.hitEnemy(enemy, COMBAT_FEEL.starfireDamage, COMBAT_FEEL.enemyKnockbackPx, time);
          hit = true;
          break;
        }
      }
      if (!hit) {
        for (const moth of this.moths) {
          if (moth.alive && Phaser.Math.Distance.Between(moth.state.x, moth.state.y, point.x, point.y) < 30) {
            this.hitMoth(moth, COMBAT_FEEL.starfireDamage);
            hit = true;
            break;
          }
        }
      }
      if (!hit && this.bossActive() && this.bossBox().contains(point.x, point.y)) {
        this.hitBoss(COMBAT_FEEL.starfireDamage, time);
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
    const now = this.time.now;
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
        this.hitEnemy(enemy, COMBAT_FEEL.chapterSkillDamage, COMBAT_FEEL.enemyKnockbackFinisherPx, now);
      }
    });
    this.moths.forEach((moth) => { if (moth.alive && area.contains(moth.state.x, moth.state.y)) this.hitMoth(moth, 99); });
    if (this.bossActive() && Phaser.Geom.Rectangle.Overlaps(area, this.bossBox())) this.hitBoss(COMBAT_FEEL.chapterSkillDamage, now);
  }

  private pose(frame: number, durationMs: number) {
    this.poseFrame = frame;
    this.poseUntil = this.time.now + durationMs;
  }

  private hitStop(durationMs: number) {
    if (this.reducedMotion) return;
    this.hitStopUntil = Math.max(this.hitStopUntil, this.time.now + durationMs);
  }

  // ───────────────────────── 受傷與死亡 ─────────────────────────

  private hurtPlayer(amount: number, fromX: number, ignoreInvulnerable = false) {
    const now = this.time.now;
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
    this.player.setTint(0xff9d8a);
    this.time.delayedCall(140, () => this.player.clearTint());
    if (!this.reducedMotion) this.cameras.main.shake(140, 0.005);
    if (this.health <= 0) this.die();
  }

  private die() {
    this.resolved = true;
    this.showMessage('燈火熄了……', 1_400);
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    body.setVelocity(0, 0);
    this.tweens.add({ targets: this.player, alpha: 0, duration: 700 });
    this.cameras.main.fadeOut(1_100, 3, 5, 8);
    this.time.delayedCall(1_200, () => {
      const lamp = this.currentLamp;
      this.run = {
        ...this.run,
        playerHealth: MAX_HEALTH,
        checkpoint: lamp ? { x: lamp.x, y: G, lanternEnergy: MAX_ENERGY } : undefined,
      };
      this.registry.set('adventureRun', this.run);
      this.registry.set('adventureProfile', this.profile);
      this.scene.restart();
    });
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
          enemy.sprite.clearTint();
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
      this.pickups.push({ kind, view, x: x + i * 8, y, vy: -220 - i * 20, bornAt: this.time.now });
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
        if (pickup.kind === 'shard') {
          this.energy = Math.min(MAX_ENERGY, this.energy + COMBAT_FEEL.lampShardEnergy);
        } else {
          const result = collectStarSand(this.run, this.profile, pickup.view.getData('amount') as number);
          this.run = result.run;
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
    return LAMP_STANDS.find((stand) => Math.abs(this.player.x - stand.x) < 80 && this.player.y > G - 80) ?? null;
  }

  private updateLamps() {
    const lamp = this.nearLamp();
    if (lamp) {
      const key = this.usingPad ? '十字鍵上' : 'E';
      this.promptText.setText(`${key}　點燈・記錄旅途`).setPosition(lamp.x, G - 170).setVisible(true);
    } else {
      this.promptText.setVisible(false);
    }
  }

  private tryInteract() {
    const lamp = this.nearLamp();
    if (!lamp || this.resolved) return;
    this.health = MAX_HEALTH;
    this.energy = MAX_ENERGY;
    this.currentLamp = lamp;
    const firstTime = !this.litLamps.has(lamp.id);
    this.litLamps.add(lamp.id);
    this.refreshLampViews();
    this.ring(lamp.x, G - 128, 0xffe2a0, 120);
    this.run = { ...this.run, playerHealth: MAX_HEALTH, checkpoint: { x: lamp.x, y: G, lanternEnergy: MAX_ENERGY } };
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
    TUTORIAL_HINTS.forEach((hint, index) => {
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

  private bossActive() {
    return this.boss.mode !== 'dormant' && this.boss.mode !== 'awakening' && this.boss.mode !== 'defeated';
  }

  private bossBox() {
    return new Phaser.Geom.Rectangle(NIGHT_ONE.bossX - 120, G - 330 + this.bossSprite.y - (G + 6), 240, 330);
  }

  private heartPoint() {
    return { x: NIGHT_ONE.bossX, y: this.bossSprite.y - 190 };
  }

  private updateBoss(time: number, delta: number) {
    if (!this.arenaLocked && this.player.x > NIGHT_ONE.arenaGateX && this.boss.mode === 'dormant') {
      this.arenaLocked = true;
      this.arenaWall.setVisible(true).setAlpha(0);
      this.tweens.add({ targets: this.arenaWall, alpha: 1, duration: 400 });
      this.cameras.main.stopFollow();
      this.cameras.main.pan(NIGHT_ONE.arenaLeft + GAME_WIDTH / 2, GAME_HEIGHT / 2, 700, 'Sine.easeInOut');
      this.boss = awakenBoss(this.boss, time);
      this.bossSprite.setTint(0xb7bdb8);
      this.tweens.add({ targets: this.bossSprite, y: G - 4, duration: 200, yoyo: true, repeat: 3 });
      if (!this.reducedMotion) this.cameras.main.shake(800, 0.004);
      this.speak(BOSS_LINES.intro, 1_900);
    }
    if (this.boss.mode === 'dormant') return;

    const result = stepBoss(this.boss, time);
    this.boss = result.state;
    result.events.forEach((event) => this.onBossEvent(event, time));

    if (this.boss.shellIntact) {
      const lantern = this.lanternPoint();
      const heart = this.heartPoint();
      const lit = this.raised && Phaser.Math.Distance.Between(lantern.x, lantern.y, heart.x, heart.y)
        <= lanternLightRadius(this.energy, true) + 40;
      const exposure = exposeBossShell(this.boss, lit, delta, time);
      this.boss = exposure.state;
      if (exposure.broke) this.onBossEvent({ type: 'shellBroken' }, time);
    }

    this.drawBossTelegraph(time);
    this.updateRocks(time);
    this.updateMistWave(delta);
    this.drawBossHeart(time);

    // 頭目身體接觸
    if (this.bossActive() && this.boss.mode !== 'kneel' && this.boss.mode !== 'stagger'
      && Phaser.Geom.Rectangle.Overlaps(this.playerBox(), new Phaser.Geom.Rectangle(NIGHT_ONE.bossX - 80, G - 260, 160, 260))) {
      this.hurtPlayer(10, NIGHT_ONE.bossX);
    }
    this.bossSprite.setAlpha(1);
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
        this.telegraphAttack = event.attack;
        this.telegraphStartedAt = time;
        this.telegraphEndsAt = time + event.durationMs;
        if (event.attack === 'slam') {
          this.tweens.add({ targets: this.bossSprite, y: G - 24, duration: event.durationMs * 0.85, ease: 'Sine.easeOut' });
        } else if (event.attack === 'rockfall') {
          this.spawnRocks(event.count);
          this.tweens.add({ targets: this.bossSprite, angle: -3, duration: event.durationMs / 2, yoyo: true });
        } else {
          this.tweens.add({ targets: this.bossSprite, scaleX: BOSS_SCALE * 1.06, duration: event.durationMs, ease: 'Sine.easeIn' });
        }
        break;
      case 'strike':
        this.telegraphAttack = null;
        this.bossCrack.clear();
        if (event.attack === 'slam') {
          this.tweens.killTweensOf(this.bossSprite);
          this.tweens.add({ targets: this.bossSprite, y: G + 6, duration: 70, ease: 'Quad.easeIn' });
          if (!this.reducedMotion) this.cameras.main.shake(260, 0.009);
          this.burst(NIGHT_ONE.bossX - 180, G - 10, 0xb6ab92, 14);
          this.burst(NIGHT_ONE.bossX + 180, G - 10, 0xb6ab92, 14);
          const body = this.player.body as Phaser.Physics.Arcade.Body;
          const grounded = body.blocked.down || body.touching.down || body.bottom > G - 18;
          if (slamHits(NIGHT_ONE.bossX, this.player.x, grounded, event.reach)) this.hurtPlayer(event.damage, NIGHT_ONE.bossX);
        } else if (event.attack === 'rockfall') {
          this.dropRocks(event.damage);
        } else {
          this.tweens.add({ targets: this.bossSprite, scaleX: BOSS_SCALE, duration: 120 });
          this.startMistWave();
        }
        break;
      case 'kneel':
        this.tweens.add({ targets: this.bossSprite, y: G + 40, angle: 4, duration: 260, ease: 'Quad.easeOut',
          onComplete: () => this.time.delayedCall(event.durationMs - 300, () => {
            this.tweens.add({ targets: this.bossSprite, y: G + 6, angle: 0, duration: 260 });
          }) });
        this.showHintOnce(-3, '石門守像跪下喘息了　・　趁現在');
        break;
      case 'phase':
        this.telegraphAttack = null;
        this.bossCrack.clear();
        this.clearRocks();
        this.tweens.killTweensOf(this.bossSprite);
        this.bossSprite.setPosition(NIGHT_ONE.bossX, G + 6).setAngle(0).setScale(BOSS_SCALE);
        if (!this.reducedMotion) this.cameras.main.shake(900, 0.006);
        this.showMessage(event.phase === 2 ? BOSS_LINES.phaseTwo : BOSS_LINES.phaseThree, 2_200);
        if (event.phase === 3) this.bossSprite.setTint(0xd9a58a);
        break;
      case 'shellGrown':
        break;
      case 'shellBroken':
        this.burst(this.heartPoint().x, this.heartPoint().y, 0xffe9b8, 26);
        this.ring(this.heartPoint().x, this.heartPoint().y, 0xffe9b8, 160);
        this.telegraphAttack = null;
        this.bossCrack.clear();
        this.clearRocks();
        this.mistWave?.view.destroy();
        this.mistWave = null;
        this.tweens.killTweensOf(this.bossSprite);
        this.bossSprite.setPosition(NIGHT_ONE.bossX, G + 30).setAngle(6).setScale(BOSS_SCALE);
        this.showMessage('夜殼碎裂　・　石門守像動彈不得，傷害加倍', 1_800);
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
    const result = damageBoss(this.boss, damage, now);
    this.boss = result.state;
    if (result.blockedByShell) {
      this.ring(this.heartPoint().x, this.heartPoint().y, 0x8fb2c4, 60);
      this.showHintOnce(-4, '門心的夜殼擋住了攻擊　・　舉燈照它 1.2 秒');
      return;
    }
    if (result.dealt > 0) {
      this.bossSprite.setTintFill(0xfff4e0);
      this.time.delayedCall(60, () => {
        if (this.boss.phase === 3) this.bossSprite.setTint(0xd9a58a);
        else this.bossSprite.clearTint();
      });
      this.damageNumber(NIGHT_ONE.bossX + Phaser.Math.Between(-60, 60), G - 340, result.dealt);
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
      const reach = STONE_GATE.slamReach * progress;
      this.bossCrack.lineStyle(4, 0xffb366, 0.35 + progress * 0.6);
      for (let side = -1; side <= 1; side += 2) {
        let x = NIGHT_ONE.bossX;
        let y = G + 4;
        this.bossCrack.beginPath();
        this.bossCrack.moveTo(x, y);
        for (let i = 1; i <= 8; i += 1) {
          x = NIGHT_ONE.bossX + side * (reach * i) / 8;
          y = G + 4 + ((i % 2) * 6 - 3);
          this.bossCrack.lineTo(x, y);
        }
        this.bossCrack.strokePath();
      }
      this.bossCrack.fillStyle(0xffb366, 0.12 * progress);
      this.bossCrack.fillRect(NIGHT_ONE.bossX - STONE_GATE.slamReach, G - 40, STONE_GATE.slamReach * 2, 40);
    } else if (this.telegraphAttack === 'mistWave') {
      this.bossCrack.fillStyle(0xb9d2cf, 0.1 + progress * 0.25);
      this.bossCrack.fillEllipse(NIGHT_ONE.bossX, G - 30, 200 + progress * 260, 70);
    }
  }

  private spawnRocks(count: number) {
    this.clearRocks();
    const xs = [this.player.x];
    for (let i = 1; i < count; i += 1) {
      xs.push(Phaser.Math.Between(NIGHT_ONE.arenaLeft + 80, NIGHT_ONE.arenaRight - 120));
    }
    xs.forEach((x) => {
      const clamped = Phaser.Math.Clamp(x, NIGHT_ONE.arenaLeft + 60, NIGHT_ONE.arenaRight - 60);
      const shadow = this.add.ellipse(clamped, G + 2, 20, 8, 0x000000, 0.25).setDepth(6);
      this.tweens.add({ targets: shadow, width: 90, height: 18, fillAlpha: 0.6, duration: STONE_GATE.rockfallWindupMs });
      this.rocks.push({ x: clamped, shadow, stone: null });
    });
  }

  private dropRocks(damage: number) {
    this.rocks.forEach((rock) => {
      const stone = this.add.image(rock.x, -60, 'n1-rock').setDepth(9).setAngle(Phaser.Math.Between(0, 90));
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

  private updateRocks(_time: number) {
    // 落石由補間動畫處理；保留這個方法讓之後加更多落石樣式
  }

  private startMistWave() {
    this.mistWave?.view.destroy();
    const view = this.add.graphics().setDepth(9);
    this.mistWave = { left: NIGHT_ONE.bossX - 60, right: NIGHT_ONE.bossX + 60, hitDone: false, view };
  }

  private updateMistWave(delta: number) {
    const wave = this.mistWave;
    if (!wave) return;
    const step = 640 * (delta / 1_000);
    wave.left -= step;
    wave.right += step;
    wave.view.clear();
    [wave.left, wave.right].forEach((x) => {
      wave.view.fillStyle(0xcfe2df, 0.45);
      wave.view.fillEllipse(x, G - 34, 70, 72);
      wave.view.fillStyle(0xe8f4f1, 0.6);
      wave.view.fillEllipse(x, G - 26, 40, 46);
    });
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const low = body.bottom > G - 70;
    if (!wave.hitDone && low && (Math.abs(this.player.x - wave.left) < 34 || Math.abs(this.player.x - wave.right) < 34)) {
      if (this.time.now >= this.invulnerableUntil) {
        wave.hitDone = true;
        this.hurtPlayer(STONE_GATE.mistWaveDamage, NIGHT_ONE.bossX);
      }
    }
    if (wave.left < NIGHT_ONE.arenaLeft - 80 && wave.right > NIGHT_ONE.arenaRight + 80) {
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
      const progress = this.boss.shellExposureMs / STONE_GATE.shellBreakMs;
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
    const ratio = this.boss.health / STONE_GATE.maxHealth;
    g.fillStyle(0x05080c, 0.7);
    g.fillRoundedRect(x - 6, y - 6, width + 12, 18, 6);
    g.fillStyle(0x6d2f2a, 1);
    g.fillRect(x, y, width * ratio, 6);
    g.fillStyle(0xd88a6a, 1);
    g.fillRect(x, y, width * ratio, 3);
    g.lineStyle(1, 0xc6a568, 0.7);
    [STONE_GATE.phaseTwoAt, STONE_GATE.phaseThreeAt].forEach((mark) => g.lineBetween(x + width * mark, y - 3, x + width * mark, y + 9));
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
    this.tweens.add({ targets: this.bossSprite, alpha: 0, y: G + 120, angle: 8, duration: 1_600, ease: 'Quad.easeIn' });
    this.burst(NIGHT_ONE.bossX, G - 160, 0xb6ab92, 40);

    this.profile = unlockStoryChapter(unlockQSkill(this.profile), STONE_GATE_CHAPTER_ID);
    this.time.delayedCall(1_400, () => {
      this.tweens.add({ targets: this.stoneGateGlow, alpha: 1, duration: 1_600 });
      this.cameras.main.flash(500, 255, 230, 180);
      this.speak(BOSS_LINES.ending, 2_700, () => this.finishNight());
    });
  }

  private finishNight() {
    // 把第 1 夜的兩個關卡（草偶、石門守像）都記為勝利，再交給第 2 夜
    let run = this.run;
    let profile = this.profile;
    while (run.status === 'active' && run.stageIndex <= 1) {
      const receipt = recordEncounterVictory(run, profile, this.health);
      profile = receipt.profile;
      run = receipt.run;
      if (run.stageIndex >= 1 || run.status !== 'active') break;
      run = advanceAdventure(run);
    }
    const nextRun = { ...advanceAdventure(run), playerHealth: Math.max(this.health, 60) };
    this.profile = profile;
    saveAdventureProfile(profile);
    this.registry.set('adventureProfile', profile);
    this.registry.set('adventureRun', nextRun);
    saveAdventureCheckpoint(nextRun, profile);
    this.cameras.main.fadeOut(900, 5, 8, 12);
    this.time.delayedCall(950, () => this.scene.start('ActionAdventureScene'));
  }

  // ───────────────────────── 畫面效果 ─────────────────────────

  private playerBox() {
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    return new Phaser.Geom.Rectangle(body.x, body.y, body.width, body.height);
  }

  private drawDarkness() {
    const camera = this.cameras.main;
    this.darkness.clear();
    this.darkness.fill(0x03060a, 0.58);
    const lantern = this.lanternPoint();
    const radius = lanternLightRadius(this.energy, this.raised) * 1.25;
    this.lightBrush.setScale(radius / 128);
    this.darkness.erase(this.lightBrush, lantern.x - camera.scrollX, lantern.y - camera.scrollY);
    LAMP_STANDS.forEach((stand) => {
      if (!this.litLamps.has(stand.id)) return;
      const sx = stand.x - camera.scrollX;
      if (sx < -300 || sx > GAME_WIDTH + 300) return;
      this.lightBrush.setScale(2.1);
      this.darkness.erase(this.lightBrush, sx, G - 130 - camera.scrollY);
    });
    if (this.stoneGateGlow.alpha > 0.05) {
      this.lightBrush.setScale(4 * this.stoneGateGlow.alpha);
      this.darkness.erase(this.lightBrush, NIGHT_ONE.stoneGateX - camera.scrollX, G - 170 - camera.scrollY);
    }
    if (this.telegraphAttack === 'slam') {
      this.lightBrush.setScale(2.4);
      this.darkness.erase(this.lightBrush, NIGHT_ONE.bossX - camera.scrollX, G - camera.scrollY);
    }
  }

  private drawHud() {
    const g = this.hud;
    g.clear();
    // 五根蠟燭＝生命（每根 20）
    for (let i = 0; i < 5; i += 1) {
      const x = 34 + i * 26;
      const fill = Phaser.Math.Clamp((this.health - i * 20) / 20, 0, 1);
      g.fillStyle(0x2a2622, 0.9);
      g.fillRoundedRect(x - 6, 40, 12, 30, 3);
      g.fillStyle(0xe9dcc0, 0.95);
      g.fillRoundedRect(x - 6, 40 + 30 * (1 - fill), 12, 30 * fill, 3);
      if (fill > 0) {
        g.fillStyle(0xffc36b, 0.95);
        g.fillEllipse(x, 34 + 30 * (1 - fill), 7, 12);
      }
    }
    // 燈火
    const ratio = this.energy / MAX_ENERGY;
    g.fillStyle(0x05080c, 0.65);
    g.fillRoundedRect(26, 80, 164, 10, 4);
    g.fillStyle(this.raised ? 0xffe2a0 : COLORS.energy, 1);
    g.fillRoundedRect(28, 82, 160 * ratio, 6, 3);
    // 星沙
    g.fillStyle(COLORS.energy, 0.96);
    g.fillPoints([
      { x: 40, y: 96 }, { x: 43, y: 102 }, { x: 49, y: 104 }, { x: 43, y: 106 },
      { x: 40, y: 112 }, { x: 37, y: 106 }, { x: 31, y: 104 }, { x: 37, y: 102 },
    ], true);
    this.sandText.setText(`${this.profile.starSand}`);
  }

  private spawnAfterimage() {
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
