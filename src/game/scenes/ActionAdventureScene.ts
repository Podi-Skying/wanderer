import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { ENCOUNTERS, ENCOUNTER_REWARDS, type EnemyDefinition } from '../data/enemies';
import {
  advanceAdventure,
  collectAdventureCoins,
  createAdventureProfile,
  createAdventureRun,
  recordAdventureDefeat,
  recordEncounterVictory,
  loadAdventureProfile,
  saveAdventureProfile,
  type AdventureProfile,
  type AdventureRun,
} from '../systems/adventure';
import {
  ACTION_RULES,
  createActionCombatState,
  damageEnemy,
  damagePlayer,
  regenerateLantern,
  trySpendLantern,
  type ActionCombatState,
} from '../systems/actionCombat';
import { addText, COLORS, drawPanel, SERIF, UI_METRICS } from '../ui/draw';

const LEVEL_WIDTH = 2_800;
const FLOOR_TOP = 620;
const HERO_SCALE = 0.34;

type KeyMap = Record<'A' | 'D' | 'LEFT' | 'RIGHT' | 'SPACE' | 'W' | 'UP' | 'X' | 'C' | 'SHIFT' | 'R', Phaser.Input.Keyboard.Key>;

function pressed(...keys: Phaser.Input.Keyboard.Key[]) {
  return keys.some((key) => Phaser.Input.Keyboard.JustDown(key));
}

type SkillKind = 'dash' | 'slash' | 'spell';

interface SkillWidget {
  x: number;
  y: number;
  key: string;
  kind: SkillKind;
  cooldownMs: number;
  icon: Phaser.GameObjects.Graphics;
  ring: Phaser.GameObjects.Graphics;
  timer: Phaser.GameObjects.Text;
  keyBadge: Phaser.GameObjects.Text;
  background: Phaser.GameObjects.Arc;
  focus: Phaser.GameObjects.Graphics;
  hitArea: Phaser.GameObjects.Zone;
  hovered: boolean;
}

interface CoinPickup {
  display: Phaser.GameObjects.Container;
  value: number;
}

export class ActionAdventureScene extends Phaser.Scene {
  private run!: AdventureRun;
  private profile!: AdventureProfile;
  private encounter!: EnemyDefinition;
  private state!: ActionCombatState;
  private keys!: KeyMap;
  private player!: Phaser.Physics.Arcade.Sprite;
  private platforms!: Phaser.Physics.Arcade.StaticGroup;
  private groundPlatforms!: Phaser.Physics.Arcade.StaticGroup;
  private enemy!: Phaser.GameObjects.Image;
  private enemyShadow!: Phaser.GameObjects.Ellipse;
  private enemyAura!: Phaser.GameObjects.Ellipse;
  private enemyBar!: Phaser.GameObjects.Graphics;
  private healthBar!: Phaser.GameObjects.Graphics;
  private lanternBar!: Phaser.GameObjects.Graphics;
  private healthText!: Phaser.GameObjects.Text;
  private lanternText!: Phaser.GameObjects.Text;
  private enemyNameText!: Phaser.GameObjects.Text;
  private enemyIntentText!: Phaser.GameObjects.Text;
  private enemyIntentIcon!: Phaser.GameObjects.Graphics;
  private objectiveText!: Phaser.GameObjects.Text;
  private nightText!: Phaser.GameObjects.Text;
  private areaText!: Phaser.GameObjects.Text;
  private currencyText!: Phaser.GameObjects.Text;
  private enemyTelegraph!: Phaser.GameObjects.Graphics;
  private skillWidgets: SkillWidget[] = [];
  private skillFocusIndex = -1;
  private coinDrops: CoinPickup[] = [];
  private messageText!: Phaser.GameObjects.Text;
  private skillTooltip!: Phaser.GameObjects.Text;
  private lanternGlow!: Phaser.GameObjects.Graphics;
  private gateGlow!: Phaser.GameObjects.Arc;
  private pausePanel!: Phaser.GameObjects.Container;
  private projectile: Phaser.GameObjects.Arc | null = null;
  private projectileDirection = 1;
  private enemyProjectile: Phaser.GameObjects.Arc | null = null;
  private enemyProjectileDirection = -1;
  private reducedMotion = false;
  private facing = 1;
  private jumpCount = 0;
  private actionPoseUntil = 0;
  private nextMeleeAt = 0;
  private nextSpellAt = 0;
  private nextDashAt = 0;
  private invulnerableUntil = 0;
  private enemyNextAttackAt = 1_000;
  private enemyWindupUntil = 0;
  private enemyPatrolDirection = -1;
  private isPaused = false;
  private enemyDefeated = false;
  private hasResolved = false;

  constructor() {
    super('ActionAdventureScene');
  }

  create() {
    this.run = (this.registry.get('adventureRun') as AdventureRun | undefined) ?? createAdventureRun();
    this.profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined) ?? loadAdventureProfile();
    this.registry.set('adventureRun', this.run);
    this.registry.set('adventureProfile', this.profile);
    this.encounter = ENCOUNTERS[this.run.stageIndex] ?? ENCOUNTERS[0];
    this.enemyNextAttackAt = this.time.now + this.encounter.attackIntervalMs;
    this.state = createActionCombatState(this.run.playerHealth, this.encounter.maxHealth);
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    this.createBackground();
    this.createPlatformTexture();
    this.platforms = this.physics.add.staticGroup();
    this.groundPlatforms = this.physics.add.staticGroup();
    this.createLevelGeometry();
    this.createGate();
    this.createEnemy();
    this.createPlayer();
    this.createHud();
    this.createPausePanel();
    this.createAnimations();
    this.updateHud();
    this.updateSkillHud(this.time.now);

    this.keys = this.input.keyboard!.addKeys('A,D,LEFT,RIGHT,SPACE,W,UP,X,C,SHIFT,R') as KeyMap;
    this.input.keyboard!.on('keydown', this.handleKeyDown, this);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      this.input.keyboard?.off('keydown', this.handleKeyDown, this);
      this.projectile?.destroy();
      this.projectile = null;
      this.enemyProjectile?.destroy();
      this.enemyProjectile = null;
      this.coinDrops.forEach(({ display }) => display.destroy());
      this.coinDrops = [];
    });

    this.cameras.main.setBounds(0, 0, LEVEL_WIDTH, GAME_HEIGHT);
    this.cameras.main.startFollow(this.player, true, 0.09, 0.08);
    this.cameras.main.setFollowOffset(-160, 5);
    this.cameras.main.fadeIn(350, 7, 10, 16);
  }

  update(time: number, delta: number) {
    if (this.isPaused || this.hasResolved) return;

    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const left = this.keys.A.isDown || this.keys.LEFT.isDown;
    const right = this.keys.D.isDown || this.keys.RIGHT.isDown;
    const direction = Number(right) - Number(left);
    const grounded = body.blocked.down || body.touching.down || body.onFloor();
    if (grounded) this.jumpCount = 0;

    if (direction !== 0) {
      this.facing = direction;
      if (time >= this.actionPoseUntil) body.setVelocityX(direction * 255);
    } else if (time >= this.actionPoseUntil && time >= this.nextDashAt - 500) {
      body.setVelocityX(body.velocity.x * 0.82);
    }
    this.player.setFlipX(this.facing < 0);

    if (pressed(this.keys.SPACE, this.keys.W, this.keys.UP)) this.jump(grounded);
    if (pressed(this.keys.SHIFT)) this.dash(time);
    if (pressed(this.keys.X)) this.melee(time);
    if (pressed(this.keys.C)) this.castSpell(time);

    this.state = regenerateLantern(this.state, delta);
    this.updateEnemy(time, delta);
    this.updateProjectile(delta);
    this.updateEnemyProjectile(delta, time);
    this.updateCoinPickups();
    this.updatePlayerPose(time, grounded);
    this.updateSkillHud(time);
    this.updateLanternLight(time);
    this.updateHud();

    if (this.player.y > GAME_HEIGHT + 120) this.takeDamage(ACTION_RULES.fallDamage, time, true);
  }

  private createBackground() {
    for (let segment = 0; segment < 4; segment += 1) {
      const backdrop = this.add.image(GAME_WIDTH / 2 + segment * GAME_WIDTH, GAME_HEIGHT / 2, 'forest-passage')
        .setDisplaySize(GAME_WIDTH, GAME_HEIGHT)
        .setTint(0x78808b)
        .setScrollFactor(0.18)
        .setDepth(-30);
      if (segment % 2 === 1) backdrop.setFlipX(true);
    }

    const trunks = this.add.graphics().setScrollFactor(0.38).setDepth(-18);
    for (let x = 100; x < LEVEL_WIDTH + 220; x += 270) {
      const trunkWidth = 30 + (Math.floor(x / 270) % 3) * 17;
      trunks.fillStyle(0x101923, 0.56);
      trunks.fillPoints([
        { x: x - trunkWidth, y: 0 }, { x: x + trunkWidth, y: 0 },
        { x: x + trunkWidth * 0.55, y: 325 }, { x: x + trunkWidth * 1.6, y: 385 },
        { x: x - trunkWidth * 0.6, y: 358 }, { x: x - trunkWidth * 1.4, y: 430 },
      ], true);
    }

    this.add.rectangle(0, 0, GAME_WIDTH, GAME_HEIGHT, COLORS.ink, 0.2)
      .setOrigin(0, 0).setScrollFactor(0).setDepth(-20);
    this.createGothicRuinsBackdrop();
    const farMist = this.add.ellipse(GAME_WIDTH / 2, 455, 1_100, 98, 0x9ba5bd, 0.12)
      .setBlendMode(Phaser.BlendModes.SCREEN).setScrollFactor(0.18).setDepth(-8);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: farMist, alpha: { from: 0.07, to: 0.16 }, duration: 4_200, yoyo: true, repeat: -1 });
    }
  }

  private createGothicRuinsBackdrop() {
    const ruins = this.add.graphics().setScrollFactor(0.52).setDepth(-12);
    const windows = [330, 945, 1_590, 2_245, 2_775];
    for (const x of windows) {
      ruins.fillStyle(0x17212b, 0.72);
      ruins.fillPoints([
        { x: x - 56, y: 420 }, { x: x - 56, y: 232 }, { x, y: 163 },
        { x: x + 56, y: 232 }, { x: x + 56, y: 420 },
      ], true);
      ruins.fillStyle(0x477e89, 0.34);
      ruins.fillPoints([
        { x: x - 44, y: 397 }, { x: x - 44, y: 237 }, { x, y: 184 },
        { x: x + 44, y: 237 }, { x: x + 44, y: 397 },
      ], true);
      ruins.fillStyle(0x957bb1, 0.23);
      ruins.fillTriangle(x - 39, 371, x, 254, x - 5, 385);
      ruins.fillStyle(0x9cc3bc, 0.22);
      ruins.fillTriangle(x + 38, 371, x + 4, 254, x + 7, 385);
      ruins.lineStyle(3, 0x26333c, 0.92);
      ruins.lineBetween(x, 190, x, 418);
      ruins.lineBetween(x - 46, 308, x + 46, 308);
      ruins.lineStyle(8, 0x2a3439, 0.82);
      ruins.lineBetween(x - 67, 420, x + 67, 420);

      const pillarX = x + 138;
      ruins.fillStyle(0x1c252e, 0.82);
      ruins.fillRect(pillarX - 19, 245, 38, 365);
      ruins.fillStyle(0x303943, 0.86);
      ruins.fillRect(pillarX - 34, 232, 68, 18);
      ruins.fillRect(pillarX - 30, 602, 60, 20);
      ruins.fillPoints([
        { x: pillarX - 21, y: 246 }, { x: pillarX - 16, y: 212 },
        { x: pillarX + 11, y: 235 }, { x: pillarX + 20, y: 218 }, { x: pillarX + 19, y: 246 },
      ], true);
    }

    ruins.fillStyle(0x111923, 0.52);
    for (let x = 90; x < LEVEL_WIDTH; x += 430) {
      const rootLength = 42 + (Math.floor(x / 430) % 3) * 28;
      ruins.fillPoints([
        { x: x - 18, y: 0 }, { x: x + 18, y: 0 },
        { x: x + 9, y: rootLength }, { x: x + 2, y: rootLength + 20 },
        { x: x - 4, y: rootLength - 6 }, { x: x - 9, y: rootLength + 12 },
      ], true);
    }
  }

  private createPlatformTexture() {
    if (this.textures.exists('forest-platform')) return;
    const art = this.add.graphics();
    art.fillStyle(0x252a31, 1);
    art.fillRoundedRect(0, 0, 256, 72, 5);
    art.fillStyle(0x5b655e, 1);
    art.fillRect(0, 0, 256, 8);
    art.lineStyle(2, 0x14191e, 0.8);
    art.lineBetween(18, 28, 89, 28);
    art.lineBetween(142, 47, 220, 47);
    art.lineStyle(1, 0x899083, 0.35);
    art.lineBetween(113, 10, 113, 70);
    art.generateTexture('forest-platform', 256, 72);
    art.destroy();
  }

  private createLevelGeometry() {
    this.physics.world.setBounds(0, 0, LEVEL_WIDTH, GAME_HEIGHT + 340);
    this.addPlatform(520, FLOOR_TOP, 1_040, 120, true);
    this.addPlatform(2_010, FLOOR_TOP, 1_580, 120, true);
    this.addPlatform(480, 490, 220, 18);
    this.addPlatform(865, 490, 245, 18);
    this.addPlatform(1_150, 560, 145, 24);
    this.addPlatform(1_585, 490, 230, 18);
    this.addPlatform(1_855, 490, 218, 18);
    this.addPlatform(2_235, 490, 180, 18);
    this.addPlatform(2_570, 490, 150, 18);
    this.physics.world.setBoundsCollision(true, true, true, false);
  }

  private addPlatform(centerX: number, topY: number, width: number, height: number, ground = false) {
    const platformY = topY + height / 2;
    const group = ground ? this.groundPlatforms : this.platforms;
    const platform = group.create(centerX, platformY, 'forest-platform') as Phaser.Physics.Arcade.Image;
    platform.setDisplaySize(width, height).setDepth(-1).setVisible(false);
    platform.refreshBody();
    this.drawPlatformArt(centerX, topY, width, height, ground);
  }

  private drawPlatformArt(centerX: number, topY: number, width: number, height: number, ground: boolean) {
    const left = centerX - width / 2;
    const right = centerX + width / 2;
    const art = this.add.graphics().setDepth(-0.5);
    const capDepth = Math.min(ground ? 18 : 9, height);
    const stoneTones = [0x323849, 0x3a3e50, 0x2e3745, 0x414153];

    // The collision remains rectangular, while the drawn underside breaks into natural rock and roots.
    const underside = ground ? [
      new Phaser.Geom.Point(left, topY + capDepth + 5),
      new Phaser.Geom.Point(left + width * 0.08, topY + capDepth + 15),
      new Phaser.Geom.Point(left + width * 0.13, topY + height - 16),
      new Phaser.Geom.Point(left + width * 0.24, topY + height - 5),
      new Phaser.Geom.Point(left + width * 0.36, topY + height - 19),
      new Phaser.Geom.Point(left + width * 0.47, topY + height - 3),
      new Phaser.Geom.Point(left + width * 0.59, topY + height - 12),
      new Phaser.Geom.Point(left + width * 0.72, topY + height - 2),
      new Phaser.Geom.Point(left + width * 0.83, topY + height - 22),
      new Phaser.Geom.Point(left + width * 0.93, topY + height - 9),
      new Phaser.Geom.Point(right, topY + capDepth + 7),
    ] : [
      new Phaser.Geom.Point(left, topY + capDepth + 3),
      new Phaser.Geom.Point(left + width * 0.3, topY + height - 2),
      new Phaser.Geom.Point(left + width * 0.52, topY + height - 5),
      new Phaser.Geom.Point(left + width * 0.74, topY + height - 1),
      new Phaser.Geom.Point(right, topY + capDepth + 3),
    ];
    art.fillStyle(0x151b28, 0.98);
    art.fillPoints([
      ...underside,
      new Phaser.Geom.Point(right, topY + capDepth),
      new Phaser.Geom.Point(left, topY + capDepth),
    ], true);
    if (ground) {
      art.fillStyle(0x273043, 0.48);
      art.fillPoints([
        new Phaser.Geom.Point(left + width * 0.09, topY + capDepth + 18),
        new Phaser.Geom.Point(left + width * 0.23, topY + capDepth + 24),
        new Phaser.Geom.Point(left + width * 0.28, topY + height - 24),
        new Phaser.Geom.Point(left + width * 0.17, topY + height - 34),
      ], true);
      art.fillPoints([
        new Phaser.Geom.Point(left + width * 0.67, topY + capDepth + 17),
        new Phaser.Geom.Point(left + width * 0.87, topY + capDepth + 23),
        new Phaser.Geom.Point(left + width * 0.91, topY + height - 30),
        new Phaser.Geom.Point(left + width * 0.77, topY + height - 18),
      ], true);
    }

    let tileIndex = 0;
    for (let tileX = left; tileX < right; tileIndex += 1) {
      const tileWidth = Math.min(ground ? 84 + (tileIndex % 3) * 19 : 58 + (tileIndex % 2) * 17, right - tileX);
      const inset = tileIndex === 0 ? 0 : 2;
      const tileLeft = tileX + inset;
      const tileRight = Math.min(right, tileX + tileWidth - 1);
      const lipY = topY + (tileIndex % 4 === 2 ? 2 : 0);
      const lowerY = Math.min(topY + capDepth, lipY + (ground ? 13 : 8));
      art.fillStyle(stoneTones[tileIndex % stoneTones.length], 0.98);
      art.fillPoints([
        { x: tileLeft, y: lipY + 3 }, { x: tileLeft + 6, y: lipY },
        { x: tileRight - 5, y: lipY }, { x: tileRight, y: lipY + 3 },
        { x: tileRight - 2, y: lowerY }, { x: tileLeft + 2, y: lowerY },
      ], true);
      art.lineStyle(1, 0x89909a, 0.26);
      art.lineBetween(tileLeft + 7, lipY + 2, tileRight - 8, lipY + 2);
      art.lineStyle(1, 0x141a25, 0.78);
      art.lineBetween(tileRight - 2, lowerY, tileRight - 4, Math.min(topY + height - 2, lowerY + 9));
      if (tileIndex % 3 === 1 && tileWidth > 52) {
        art.lineBetween(tileLeft + tileWidth * 0.63, lipY + 4, tileLeft + tileWidth * 0.58, lowerY - 2);
        art.lineBetween(tileLeft + tileWidth * 0.58, lowerY - 2, tileLeft + tileWidth * 0.68, lowerY - 5);
      }
      tileX += tileWidth;
    }

    art.lineStyle(1, 0x829185, ground ? 0.44 : 0.34);
    for (let mossX = left + 26; mossX < right - 18; mossX += ground ? 188 : 104) {
      const mossWidth = ground ? 28 + (Math.floor(mossX / 188) % 3) * 9 : 24;
      art.lineBetween(mossX, topY + 1, mossX + mossWidth, topY + 1);
      art.fillStyle(0x647c70, 0.64);
      art.fillEllipse(mossX + 5, topY + 2, 11, 4);
      art.fillEllipse(mossX + mossWidth - 4, topY + 2, 12, 4);
      if (ground && Math.floor(mossX / 188) % 3 === 0) {
        art.fillStyle(0x718a78, 0.86);
        art.fillPoints([
          { x: mossX + 9, y: topY + 2 }, { x: mossX + 7, y: topY - 7 }, { x: mossX + 13, y: topY + 1 },
          { x: mossX + 17, y: topY - 5 }, { x: mossX + 17, y: topY + 2 },
        ], true);
        art.fillStyle(0x536e67, 0.9);
        art.fillPoints([
          { x: mossX + 19, y: topY + 2 }, { x: mossX + 24, y: topY - 6 }, { x: mossX + 23, y: topY + 2 },
        ], true);
        art.fillStyle(0x8b77aa, 0.58);
        art.fillCircle(mossX + mossWidth + 5, topY - 1, 2);
        art.fillStyle(0xb4a0c5, 0.44);
        art.fillCircle(mossX + mossWidth + 9, topY - 3, 1.5);
      }
    }

    if (ground) {
      art.lineStyle(2, 0x111722, 0.74);
      for (let seamX = left + 145; seamX < right; seamX += 263) {
        art.lineBetween(seamX, topY + capDepth + 4, seamX - 7, Math.min(topY + height - 8, topY + capDepth + 32));
        art.lineBetween(seamX - 7, topY + capDepth + 32, seamX + 5, Math.min(topY + height - 6, topY + capDepth + 46));
      }
    }
  }

  private createGate() {
    const gateX = LEVEL_WIDTH - 145;
    const gate = this.add.graphics().setDepth(3);
    gate.lineStyle(10, 0x263333, 0.95);
    gate.strokePoints([
      { x: gateX - 52, y: FLOOR_TOP }, { x: gateX - 52, y: FLOOR_TOP - 74 },
      { x: gateX - 32, y: FLOOR_TOP - 108 }, { x: gateX, y: FLOOR_TOP - 121 },
      { x: gateX + 32, y: FLOOR_TOP - 108 }, { x: gateX + 52, y: FLOOR_TOP - 74 },
      { x: gateX + 52, y: FLOOR_TOP },
    ], false);
    gate.lineStyle(2, 0x96aaa3, 0.52);
    gate.strokeCircle(gateX, FLOOR_TOP - 59, 25);
    gate.fillStyle(0x070d12, 0.7);
    gate.fillEllipse(gateX, FLOOR_TOP - 46, 76, 105);
    this.gateGlow = this.add.circle(gateX, FLOOR_TOP - 64, 24, 0xd2b576, 0.26)
      .setBlendMode(Phaser.BlendModes.ADD).setDepth(2);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: this.gateGlow, alpha: { from: 0.16, to: 0.42 }, scale: { from: 0.85, to: 1.16 }, duration: 2_300, yoyo: true, repeat: -1 });
    }
  }

  private createEnemy() {
    const enemyX = 2_170;
    const texture = this.textures.exists(this.encounter.spriteTexture) ? this.encounter.spriteTexture : 'forest-goblin-model';
    const accent = this.encounter.id === 'mist-hound' ? 0x91c6d3
      : this.encounter.id === 'ash-thief' ? 0xb28acb
        : this.encounter.id === 'ancient-guardian' ? 0xb99870 : 0xc77c77;
    this.enemyAura = this.add.ellipse(enemyX, FLOOR_TOP - 86, 150, 188, accent, 0.11)
      .setBlendMode(Phaser.BlendModes.ADD).setDepth(3);
    this.enemyShadow = this.add.ellipse(enemyX, FLOOR_TOP - 3, 106, 22, 0x08090c, 0.7).setDepth(4);
    const hound = this.encounter.id === 'mist-hound';
    const giant = this.encounter.id === 'ancient-guardian';
    this.enemy = this.add.image(enemyX, FLOOR_TOP, texture)
      .setOrigin(0.5, 1).setDisplaySize(giant ? 248 : hound ? 186 : 166, giant ? 248 : hound ? 142 : 174).setDepth(6);
    if (this.encounter.id === 'ash-thief' || this.encounter.id === 'night-goblin') this.enemy.setTint(0xaaa0b6);
    if (hound) this.enemy.setTint(0x9599b4);
    if (giant) this.enemy.setTint(0xa69a87);
    this.enemy.setFlipX(true);
    this.enemyTelegraph = this.add.graphics().setDepth(5);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: this.enemy, scaleY: { from: this.enemy.scaleY, to: this.enemy.scaleY * 1.035 }, duration: 1_450, yoyo: true, repeat: -1 });
      this.tweens.add({ targets: this.enemyAura, alpha: { from: 0.07, to: 0.19 }, scaleX: { from: 0.95, to: 1.08 }, duration: 1_900, yoyo: true, repeat: -1 });
    }
  }

  private createPlayer() {
    this.player = this.physics.add.sprite(155, FLOOR_TOP, 'white-cat-action', 0)
      .setOrigin(0.5, 1).setScale(HERO_SCALE).setDepth(8);
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    // Keep the physics feet aligned with the sprite ground line for reliable jump checks.
    body.setSize(144, 292).setOffset(184, 220);
    body.setCollideWorldBounds(true);
    body.setMaxVelocity(700, 850);
    body.setDragX(1_550);
    this.physics.add.collider(this.player, this.groundPlatforms);
    this.physics.add.collider(this.player, this.platforms, undefined, (playerObject, platformObject) => {
      const heroBody = (playerObject as Phaser.Physics.Arcade.Sprite).body as Phaser.Physics.Arcade.Body;
      const platformBody = (platformObject as Phaser.Physics.Arcade.Image).body as Phaser.Physics.Arcade.StaticBody;
      return heroBody.velocity.y >= 0 && heroBody.prev.y + heroBody.height <= platformBody.top + 12;
    });
    this.lanternGlow = this.add.graphics().setBlendMode(Phaser.BlendModes.ADD).setDepth(9);
  }

  private createAnimations() {
    if (!this.anims.exists('white-cat-idle')) {
      this.anims.create({ key: 'white-cat-idle', frames: [{ key: 'white-cat-action', frame: 0 }], frameRate: 1, repeat: -1 });
    }
    if (!this.anims.exists('white-cat-run')) {
      this.anims.create({
        key: 'white-cat-run',
        frames: [{ key: 'white-cat-action', frame: 1 }, { key: 'white-cat-action', frame: 2 }],
        frameRate: 9, repeat: -1,
      });
    }
    this.player.play('white-cat-idle');
  }

  private createHud() {
    const safe = UI_METRICS.safeMargin;
    drawPanel(this, safe, 22, 330, 112, COLORS.panel, 0.94, UI_METRICS.panelRadius).setScrollFactor(0).setDepth(100);
    addText(this, 48, 30, '提燈旅人', UI_METRICS.sectionText, '#e5e0d5', { fontFamily: SERIF }).setScrollFactor(0).setDepth(101);
    const coinGlyph = this.add.graphics().setScrollFactor(0).setDepth(102);
    coinGlyph.fillStyle(0x9d712f, 0.92);
    coinGlyph.fillCircle(278, 41, 10);
    coinGlyph.lineStyle(2, 0xffdf8c, 0.95);
    coinGlyph.strokeCircle(278, 41, 8);
    coinGlyph.lineStyle(2, 0xe6bd65, 0.95);
    coinGlyph.lineBetween(278, 36, 278, 46);
    coinGlyph.lineBetween(275, 38, 281, 38);
    coinGlyph.lineBetween(275, 44, 281, 44);
    this.currencyText = addText(this, 330, 30, '', 15, '#f1c66d', { fontFamily: SERIF, align: 'right' })
      .setOrigin(1, 0).setScrollFactor(0).setDepth(102);

    addText(this, 48, 55, '生命', UI_METRICS.bodyText, '#c97878', { fontFamily: SERIF }).setScrollFactor(0).setDepth(101);
    this.healthText = addText(this, 330, 54, '', 14, '#f1e8da', { fontFamily: SERIF, align: 'right' })
      .setOrigin(1, 0).setScrollFactor(0).setDepth(101);
    this.healthBar = this.add.graphics().setScrollFactor(0).setDepth(101);
    addText(this, 48, 81, '燈火', UI_METRICS.bodyText, '#f1c66d', { fontFamily: SERIF }).setScrollFactor(0).setDepth(101);
    this.lanternText = addText(this, 330, 80, '', 14, '#f2d89e', { fontFamily: SERIF, align: 'right' })
      .setOrigin(1, 0).setScrollFactor(0).setDepth(101);
    this.lanternBar = this.add.graphics().setScrollFactor(0).setDepth(101);

    drawPanel(this, 487, 22, 306, 80, COLORS.panel, 0.94, UI_METRICS.panelRadius).setScrollFactor(0).setDepth(100);
    this.enemyNameText = addText(this, GAME_WIDTH / 2, 29, '', 16, '#e8dfcd', { fontFamily: SERIF, align: 'center' })
      .setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);
    this.enemyBar = this.add.graphics().setScrollFactor(0).setDepth(101);
    this.enemyIntentText = addText(this, GAME_WIDTH / 2, 75, '', 14, '#c6b9a2', { fontFamily: SERIF, align: 'center' })
      .setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);
    this.enemyIntentIcon = this.add.graphics().setScrollFactor(0).setDepth(102);

    const rightX = GAME_WIDTH - safe - 326;
    drawPanel(this, rightX, 22, 326, 80, COLORS.panel, 0.94, UI_METRICS.panelRadius).setScrollFactor(0).setDepth(100);
    this.nightText = addText(this, rightX + 16, 29, `第 ${this.run.stageIndex + 1} 夜`, 14, '#f1c66d', { fontFamily: SERIF })
      .setScrollFactor(0).setDepth(101);
    this.areaText = addText(this, rightX + 310, 29, this.encounter.areaName, 14, '#e5e0d5', { fontFamily: SERIF, align: 'right' })
      .setOrigin(1, 0).setScrollFactor(0).setDepth(101);
    this.objectiveText = addText(this, rightX + 163, 56, '', 14, '#e5e0d5', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);

    drawPanel(this, safe, 586, 235, 78, COLORS.panel, 0.94, 14).setScrollFactor(0).setDepth(100);
    this.createSkillHotbar();
    drawPanel(this, GAME_WIDTH / 2 - 252, 673, 504, 34, COLORS.panel, 0.92, 10).setScrollFactor(0).setDepth(100);
    addText(this, GAME_WIDTH / 2, 680, 'A / D 或 ← / → 移動　・　Space 跳躍　・　E 互動', 13, '#e5e0d5', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);
    this.messageText = addText(this, GAME_WIDTH / 2, 565, '', 15, '#e5e0d5', {
      fontFamily: SERIF, align: 'center', backgroundColor: '#111722d9', padding: { x: 12, y: 7 },
    }).setOrigin(0.5, 1).setScrollFactor(0).setDepth(102).setAlpha(0);
    this.skillTooltip = addText(this, 0, 0, '', 12, '#e5e0d5', {
      fontFamily: SERIF, align: 'center', backgroundColor: '#252b48f0', padding: { x: 9, y: 5 },
    }).setOrigin(0.5, 1).setScrollFactor(0).setDepth(110).setAlpha(0);
  }

  private createSkillHotbar() {
    const skills: Array<{ x: number; key: string; kind: SkillKind; cooldownMs: number }> = [
      { x: 66, key: 'Shift', kind: 'dash', cooldownMs: 1_100 },
      { x: 143, key: 'X', kind: 'slash', cooldownMs: 650 },
      { x: 220, key: 'C', kind: 'spell', cooldownMs: 3_200 },
    ];
    for (const skill of skills) {
      const { x, key, kind, cooldownMs } = skill;
      const y = 620;
      const background = this.add.circle(x, y, 26, COLORS.panelRaised, 0.98)
        .setStrokeStyle(2, COLORS.border, 0.76).setScrollFactor(0).setDepth(102);
      const icon = this.add.graphics().setScrollFactor(0).setDepth(103);
      this.drawSkillGlyph(icon, x, y, kind);
      const ring = this.add.graphics().setScrollFactor(0).setDepth(104);
      const timer = addText(this, x, y + 1, '', 12, '#fff0d0', {
        fontFamily: SERIF, fontStyle: 'bold', align: 'center', backgroundColor: '#111722e8', padding: { x: 3, y: 2 },
      }).setOrigin(0.5).setScrollFactor(0).setDepth(105);
      const keyBadge = addText(this, x + 17, y - 20, key, 9, '#e5e0d5', {
        fontFamily: SERIF, fontStyle: 'bold', align: 'center', backgroundColor: '#252b48', padding: { x: 4, y: 2 },
      }).setOrigin(0.5).setScrollFactor(0).setDepth(106);
      const focus = this.add.graphics().setScrollFactor(0).setDepth(107);
      const hitArea = this.add.zone(x, y, 68, 68).setScrollFactor(0).setDepth(108)
        .setInteractive({ useHandCursor: true });
      const widget: SkillWidget = { x, y, key, kind, cooldownMs, icon, ring, timer, keyBadge, background, focus, hitArea, hovered: false };
      hitArea.on('pointerover', () => {
        widget.hovered = true;
        this.updateSkillHud(this.time.now);
      });
      hitArea.on('pointerout', () => {
        widget.hovered = false;
        this.updateSkillHud(this.time.now);
      });
      hitArea.on('pointerdown', () => this.activateSkill(widget));
      this.skillWidgets.push(widget);
    }
  }

  private drawSkillGlyph(graphics: Phaser.GameObjects.Graphics, x: number, y: number, kind: SkillKind) {
    const color = kind === 'spell' ? 0x9fe9dd : kind === 'slash' ? 0xf0cf8c : 0xb8c9d4;
    graphics.lineStyle(3, color, 0.98);
    if (kind === 'dash') {
      graphics.beginPath();
      graphics.moveTo(x - 13, y + 7); graphics.lineTo(x + 10, y - 7); graphics.lineTo(x + 6, y + 1);
      graphics.moveTo(x - 8, y + 12); graphics.lineTo(x + 14, y - 2); graphics.lineTo(x + 10, y + 6);
      graphics.strokePath();
    } else if (kind === 'slash') {
      graphics.beginPath();
      graphics.moveTo(x - 12, y + 11); graphics.lineTo(x + 10, y - 11);
      graphics.moveTo(x - 14, y + 5); graphics.lineTo(x - 8, y + 11);
      graphics.moveTo(x + 6, y - 8); graphics.lineTo(x + 12, y - 2);
      graphics.strokePath();
    } else {
      for (let ray = 0; ray < 8; ray += 1) {
        const angle = ray * Math.PI / 4;
        graphics.lineBetween(x + Math.cos(angle) * 5, y + Math.sin(angle) * 5, x + Math.cos(angle) * 13, y + Math.sin(angle) * 13);
      }
      graphics.fillStyle(color, 1);
      graphics.fillCircle(x, y, 4);
    }
  }

  private createPausePanel() {
    this.pausePanel = this.add.container(0, 0).setScrollFactor(0).setDepth(200).setVisible(false);
    const veil = this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, 0x07090d, 0.68);
    const centerX = GAME_WIDTH / 2;
    const centerY = GAME_HEIGHT / 2;
    const panel = drawPanel(this, centerX - 292, centerY - 132, 584, 264, COLORS.panel, 0.98, 18);
    const title = addText(this, centerX, centerY - 91, '旅途暫歇', 28, '#e5e0d5', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const primaryHelp = addText(this, centerX, centerY - 32, 'A / D 或 ← / → 移動　・　Space 跳躍　・　靠近石門按 E', 14, '#e5e0d5', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const skillHelp = addText(this, centerX, centerY + 9, 'Shift 閃避　・　X 提燈斬　・　C 星火　・　Tab 選技能 / Enter 使用', 14, '#c6c4bc', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const hint = addText(this, centerX, centerY + 74, '按 Esc 繼續旅程', 15, '#f1c66d', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    this.pausePanel.add([veil, panel, title, primaryHelp, skillHelp, hint]);
  }

  private updateHud() {
    this.nightText.setText(`第 ${this.run.stageIndex + 1} 夜`);
    this.areaText.setText(this.encounter.areaName);
    this.healthText.setText(`${Math.ceil(this.state.playerHealth)} / ${this.state.maxPlayerHealth}`);
    this.lanternText.setText(`${Math.floor(this.state.lanternEnergy)} / ${this.state.maxLanternEnergy}`);
    this.currencyText.setText(`${this.profile.currency}`);
    this.drawMeter(this.healthBar, 48, 72, 282, 8, this.state.playerHealth / this.state.maxPlayerHealth, COLORS.health);
    this.drawMeter(this.lanternBar, 48, 98, 282, 8, this.state.lanternEnergy / this.state.maxLanternEnergy, COLORS.energy);
    this.enemyNameText.setText(this.enemyDefeated ? `${this.encounter.name}　・　已擊退` : this.encounter.name);
    this.drawMeter(this.enemyBar, GAME_WIDTH / 2 - 128, 54, 256, 8, this.state.enemyHealth / this.state.maxEnemyHealth, 0xa4585d);
    this.enemyIntentText.setText(this.enemyDefeated
      ? `夜行幣已散落　・　獎勵 ${ENCOUNTER_REWARDS[this.run.stageIndex]} 枚`
      : this.enemyWindupUntil > 0
        ? `即將攻擊　・　${this.encounter.attackName}　${this.encounter.attackDamage}`
        : `敵人意圖　・　${this.encounter.attackName}　${this.encounter.attackDamage}`);
    this.enemyIntentText.setColor(this.enemyWindupUntil > 0 ? '#f08b78' : '#c6b9a2');
    this.drawEnemyIntentIcon();
    const gateX = LEVEL_WIDTH - 145;
    const nearGate = Math.abs(this.player.x - gateX) <= 110;
    this.objectiveText.setText(this.enemyDefeated
      ? nearGate ? '按 E 穿越石門' : '前往已甦醒的石門'
      : '擊退守衛，喚醒石門');
    this.objectiveText.setColor(this.enemyDefeated && nearGate ? '#f1c66d' : '#e5e0d5');
  }

  private drawEnemyIntentIcon() {
    this.enemyIntentIcon.clear();
    if (this.enemyDefeated) return;
    const color = this.enemyWindupUntil > 0 ? COLORS.red : COLORS.border;
    this.enemyIntentIcon.lineStyle(2, color, 0.9);
    this.enemyIntentIcon.lineBetween(527, 78, 539, 91);
    this.enemyIntentIcon.lineBetween(533, 77, 526, 84);
    this.enemyIntentIcon.lineBetween(536, 88, 543, 82);
    this.enemyIntentIcon.lineBetween(523, 80, 527, 76);
    this.enemyIntentIcon.lineBetween(539, 93, 543, 89);
  }

  private updateSkillHud(time: number) {
    const cooldownEnds = { dash: this.nextDashAt, slash: this.nextMeleeAt, spell: this.nextSpellAt };
    let tooltipWidget: SkillWidget | undefined;
    for (let index = 0; index < this.skillWidgets.length; index += 1) {
      const widget = this.skillWidgets[index];
      const remaining = Math.max(0, cooldownEnds[widget.kind] - time);
      const needsEnergy = widget.kind === 'spell' && this.state.lanternEnergy < ACTION_RULES.spellCost;
      const ready = remaining === 0 && !needsEnergy && !this.enemyDefeated;
      const progress = Phaser.Math.Clamp(1 - remaining / widget.cooldownMs, 0, 1);
      widget.icon.setAlpha(ready ? 1 : needsEnergy ? 0.46 : 0.34);
      widget.timer.setText(remaining > 0 ? `${(remaining / 1_000).toFixed(1)}` : needsEnergy ? '不足' : '');
      widget.timer.setColor(needsEnergy ? '#c97878' : '#e5e0d5');
      widget.background.setStrokeStyle(2, ready ? COLORS.border : needsEnergy ? COLORS.red : 0x858891, ready ? 0.88 : 0.72);
      widget.ring.clear();
      widget.ring.lineStyle(3, ready ? COLORS.energy : needsEnergy ? COLORS.red : 0x858891, ready ? 0.94 : 0.82);
      if (remaining === 0) {
        widget.ring.strokeCircle(widget.x, widget.y, 29);
      } else if (progress > 0.01) {
        widget.ring.beginPath();
        widget.ring.arc(widget.x, widget.y, 29, -90, -90 + progress * 360, false);
        widget.ring.strokePath();
      }
      const focused = index === this.skillFocusIndex;
      widget.focus.clear();
      if (focused) {
        widget.focus.lineStyle(2, COLORS.energy, 0.96);
        widget.focus.strokeCircle(widget.x, widget.y, 34);
      }
      if (widget.hovered || focused) tooltipWidget = widget;
    }
    if (!tooltipWidget) {
      this.skillTooltip.setAlpha(0);
      return;
    }
    const activeWidget = tooltipWidget;
    const remaining = Math.max(0, cooldownEnds[activeWidget.kind] - time);
    const name = activeWidget.kind === 'dash' ? '迅影閃避' : activeWidget.kind === 'slash' ? '提燈斬' : '星火';
    const state = remaining > 0 ? `冷卻 ${(remaining / 1_000).toFixed(1)} 秒`
      : activeWidget.kind === 'spell' && this.state.lanternEnergy < ACTION_RULES.spellCost ? `燈火不足 ${ACTION_RULES.spellCost}`
        : this.enemyDefeated ? '本夜戰鬥已結束' : '可使用';
    this.skillTooltip.setText(`${name}　・　${state}`).setPosition(activeWidget.x, 575).setAlpha(1);
  }

  private drawMeter(graphics: Phaser.GameObjects.Graphics, x: number, y: number, width: number, height: number, ratio: number, color: number) {
    graphics.clear();
    graphics.fillStyle(COLORS.panelRaised, 0.96);
    graphics.fillRoundedRect(x, y, width, height, height / 2);
    graphics.fillStyle(color, 0.96);
    graphics.fillRoundedRect(x, y, Math.max(0, width * Phaser.Math.Clamp(ratio, 0, 1)), height, height / 2);
  }

  private jump(grounded: boolean) {
    if (grounded) this.jumpCount = 0;
    if (!grounded && this.jumpCount >= 2) return;
    this.jumpCount += 1;
    this.player.setVelocityY(this.jumpCount === 1 ? -560 : -500);
    this.actionPoseUntil = this.time.now + 120;
    this.player.anims.stop();
    this.player.setFrame(3);
  }

  private dash(time: number) {
    if (time < this.nextDashAt) return;
    this.nextDashAt = time + 1_100;
    this.invulnerableUntil = time + 290;
    this.actionPoseUntil = time + 210;
    this.player.setVelocityX(this.facing * 590);
    this.player.anims.stop();
    this.player.setFrame(3);
    if (!this.reducedMotion) this.cameras.main.shake(90, 0.0018);
    this.showMessage('迅影閃避', 460);
  }

  private melee(time: number) {
    if (time < this.nextMeleeAt || this.enemyDefeated) return;
    this.nextMeleeAt = time + 650;
    this.actionPoseUntil = time + 250;
    this.player.anims.stop();
    this.player.setFrame(4);

    const slash = this.add.graphics().setDepth(12);
    slash.lineStyle(9, 0xf17860, 0.82);
    slash.beginPath();
    const direction = this.facing;
    slash.arc(this.player.x + direction * 70, this.player.y - 82, 46, direction > 0 ? 210 : 330, direction > 0 ? 320 : 440, false);
    slash.strokePath();
    this.tweens.add({ targets: slash, alpha: 0, duration: 170, onComplete: () => slash.destroy() });

    const inFront = direction * (this.enemy.x - this.player.x) > 0;
    const inRange = Math.abs(this.enemy.x - this.player.x) <= 145 && Math.abs(this.enemy.y - this.player.y) <= 110;
    if (inFront && inRange) this.hitEnemy(ACTION_RULES.meleeDamage, '提燈斬命中');
  }

  private castSpell(time: number) {
    if (time < this.nextSpellAt || this.enemyDefeated) return;
    const result = trySpendLantern(this.state, ACTION_RULES.spellCost);
    if (!result.spent) {
      this.showMessage('提燈星火不足，稍候片刻再施法', 1_100);
      return;
    }
    this.state = result.state;
    this.nextSpellAt = time + 3_200;
    this.actionPoseUntil = time + 300;
    this.player.anims.stop();
    this.player.setFrame(5);
    this.projectile?.destroy();
    this.projectileDirection = this.facing;
    this.projectile = this.add.circle(this.player.x + this.facing * 50, this.player.y - 90, 15, 0xb9f3e6, 0.92)
      .setBlendMode(Phaser.BlendModes.ADD).setDepth(13);
    this.projectile.setStrokeStyle(3, 0x58c8ba, 0.9);
    this.showMessage('星火投射', 500);
  }

  private updateProjectile(delta: number) {
    if (!this.projectile) return;
    this.projectile.x += this.projectileDirection * 620 * Math.min(delta, 50) / 1_000;
    if (!this.enemyDefeated && Math.abs(this.projectile.x - this.enemy.x) <= 58) {
      this.projectile.destroy();
      this.projectile = null;
      this.hitEnemy(ACTION_RULES.spellDamage, '星火命中');
      return;
    }
    if (this.projectile.x < 0 || this.projectile.x > LEVEL_WIDTH) {
      this.projectile.destroy();
      this.projectile = null;
    }
  }

  private hitEnemy(amount: number, message: string) {
    if (this.enemyDefeated) return;
    this.state = damageEnemy(this.state, amount);
    this.enemy.setTintFill(0xffd9c6);
    this.time.delayedCall(90, () => this.enemy?.clearTint());
    if (!this.reducedMotion) this.cameras.main.shake(100, 0.0025);
    this.enemy.x += this.facing * 18;
    this.showMessage(`${message}　-${amount}`, 760);
    if (this.state.enemyHealth <= 0) {
      this.enemyDefeated = true;
      this.enemyWindupUntil = 0;
      this.enemyTelegraph.clear();
      this.gateGlow.setFillStyle(0xffd77f, 0.66);
      this.enemyProjectile?.destroy();
      this.enemyProjectile = null;
      this.dropCoins();
      this.tweens.killTweensOf(this.enemy);
      this.tweens.killTweensOf(this.enemyAura);
      if (this.reducedMotion) {
        this.enemy.destroy();
        this.enemyShadow.destroy();
        this.enemyAura.destroy();
      } else {
        this.tweens.add({
          targets: [this.enemy, this.enemyShadow, this.enemyAura],
          alpha: 0,
          duration: 420,
          onComplete: () => {
            this.enemy.destroy();
            this.enemyShadow.destroy();
            this.enemyAura.destroy();
          },
        });
      }
      this.showMessage('守衛倒下，夜行幣散落在地', 2_100);
    }
  }

  private updateEnemy(time: number, delta: number) {
    if (this.enemyDefeated) return;
    const distance = this.enemy.x - this.player.x;
    const id = this.encounter.id;
    const windupRange = id === 'ash-thief' ? 430 : 300;
    if (this.enemyWindupUntil === 0 && time >= this.enemyNextAttackAt && Math.abs(distance) < windupRange) {
      const windup = id === 'mist-hound' ? 470 : id === 'ancient-guardian' ? 960 : 730;
      this.enemyWindupUntil = time + windup;
      this.enemy.setTint(id === 'mist-hound' ? 0xb5e7ef : id === 'ash-thief' ? 0xd8a4ea : 0xe08d7d);
    }

    if (this.enemyWindupUntil > 0) {
      const direction = Math.sign(this.player.x - this.enemy.x) || -1;
      const reach = id === 'ash-thief' ? 310 : id === 'mist-hound' ? 180 : id === 'ancient-guardian' ? 230 : 132;
      const color = id === 'mist-hound' ? 0x8dd9e5 : id === 'ash-thief' ? 0xc48ee9 : id === 'ancient-guardian' ? 0xf28c70 : 0xe17870;
      this.enemyTelegraph.clear();
      this.enemyTelegraph.lineStyle(3, color, 0.45 + Math.sin(time * 0.025) * 0.28);
      this.enemyTelegraph.beginPath();
      this.enemyTelegraph.moveTo(this.enemy.x, FLOOR_TOP - 3);
      this.enemyTelegraph.lineTo(this.enemy.x + direction * reach, FLOOR_TOP - 3);
      this.enemyTelegraph.strokePath();
      this.enemyTelegraph.fillStyle(color, 0.12 + Math.sin(time * 0.025) * 0.06);
      this.enemyTelegraph.fillEllipse(this.enemy.x + direction * reach * 0.5, FLOOR_TOP - 2, reach, 16);

      if (time >= this.enemyWindupUntil) {
        if (id === 'ash-thief') {
          this.enemyProjectile?.destroy();
          this.enemyProjectileDirection = direction;
          this.enemyProjectile = this.add.circle(this.enemy.x + direction * 38, this.enemy.y - 88, 12, 0xd99af0, 0.95)
            .setBlendMode(Phaser.BlendModes.ADD).setDepth(14);
          this.enemyProjectile.setStrokeStyle(3, 0xf2d2ff, 0.9);
        } else {
          if (id === 'mist-hound') this.enemy.x += direction * 128;
          const attackRange = id === 'ancient-guardian' ? 226 : id === 'mist-hound' ? 178 : 140;
          if (Math.abs(this.enemy.x - this.player.x) < attackRange && Math.abs(this.enemy.y - this.player.y) < 142) {
            this.takeDamage(this.encounter.attackDamage, time);
          }
        }
        this.enemyWindupUntil = 0;
        this.enemyNextAttackAt = time + this.encounter.attackIntervalMs;
        this.enemy.clearTint();
        this.enemyTelegraph.clear();
      }
    } else {
      const close = Math.abs(distance) < 240;
      if (!close) this.enemy.x += this.enemyPatrolDirection * 44 * Math.min(delta, 50) / 1_000;
      if (this.enemy.x < 1_870) this.enemyPatrolDirection = 1;
      if (this.enemy.x > 2_285) this.enemyPatrolDirection = -1;
      this.enemy.setFlipX(this.enemyPatrolDirection > 0);
    }
    this.enemyShadow.x = this.enemy.x;
    this.enemyAura.x = this.enemy.x;
  }

  private updateEnemyProjectile(delta: number, time: number) {
    if (!this.enemyProjectile) return;
    this.enemyProjectile.x += this.enemyProjectileDirection * 430 * Math.min(delta, 50) / 1_000;
    if (Math.abs(this.enemyProjectile.x - this.player.x) < 38 && Math.abs(this.enemyProjectile.y - (this.player.y - 78)) < 84) {
      this.enemyProjectile.destroy();
      this.enemyProjectile = null;
      this.takeDamage(this.encounter.attackDamage, time);
      return;
    }
    if (this.enemyProjectile.x < 0 || this.enemyProjectile.x > LEVEL_WIDTH) {
      this.enemyProjectile.destroy();
      this.enemyProjectile = null;
    }
  }

  private dropCoins() {
    const coinValue = 2 + Math.floor(this.run.stageIndex / 2);
    for (let index = 0; index < 3; index += 1) {
      const x = this.enemy.x + (index - 1) * 38;
      const y = FLOOR_TOP - 24 - (index === 1 ? 12 : 0);
      const display = this.add.container(x, y).setDepth(11);
      const aura = this.add.circle(0, 0, 17, 0xf4c66e, 0.13).setBlendMode(Phaser.BlendModes.ADD);
      const edge = this.add.circle(0, 0, 10, 0x9c702d, 0.98).setStrokeStyle(2, 0xffdf8b, 0.98);
      const center = this.add.circle(0, 0, 6, 0xd7a547, 1).setStrokeStyle(1, 0xffefb1, 0.8);
      const rune = this.add.graphics();
      rune.lineStyle(2, 0xffefb1, 0.96);
      rune.lineBetween(-2, -4, 2, -4);
      rune.lineBetween(-2, 0, 2, 0);
      rune.lineBetween(-2, 4, 2, 4);
      display.add([aura, edge, center, rune]);
      this.coinDrops.push({ display, value: coinValue });
      if (!this.reducedMotion) {
        this.tweens.add({ targets: display, y: y - 12, scaleX: { from: 0.92, to: 1.06 }, duration: 620 + index * 90, yoyo: true, repeat: -1 });
      }
    }
  }

  private updateCoinPickups() {
    for (let index = this.coinDrops.length - 1; index >= 0; index -= 1) {
      const pickup = this.coinDrops[index];
      if (Phaser.Math.Distance.Between(this.player.x, this.player.y - 55, pickup.display.x, pickup.display.y) > 54) continue;
      const receipt = collectAdventureCoins(this.run, this.profile, pickup.value);
      this.run = receipt.run;
      this.profile = receipt.profile;
      this.registry.set('adventureRun', this.run);
      this.registry.set('adventureProfile', this.profile);
      saveAdventureProfile(this.profile);
      this.coinDrops.splice(index, 1);
      this.tweens.killTweensOf(pickup.display);
      this.tweens.add({
        targets: pickup.display, alpha: 0, scale: 0.24, y: pickup.display.y - 22, duration: 220,
        onComplete: () => pickup.display.destroy(),
      });
      this.showMessage(`拾獲夜行幣 +${receipt.coins}　・　持有 ${this.profile.currency}`, 1_100);
    }
  }

  private takeDamage(amount: number, time: number, fell = false) {
    if (time < this.invulnerableUntil || this.hasResolved) return;
    this.invulnerableUntil = time + ACTION_RULES.invulnerabilityMs;
    this.state = damagePlayer(this.state, amount);
    this.run.playerHealth = this.state.playerHealth;
    if (fell) {
      this.player.setPosition(Math.max(155, this.cameras.main.scrollX + 120), FLOOR_TOP);
      this.player.setVelocity(0, 0);
      this.showMessage('旅人被提燈的微光帶回小徑', 1_200);
    } else {
      this.player.setTintFill(0xff8f7e);
      this.time.delayedCall(130, () => this.player?.clearTint());
      this.player.setVelocityX(-this.facing * 210);
      if (!this.reducedMotion) this.cameras.main.shake(160, 0.003);
      this.showMessage(`受擊　-${amount} 生命`, 800);
    }
    if (this.state.playerHealth <= 0) this.finishRunDefeat();
  }

  private updatePlayerPose(time: number, grounded: boolean) {
    if (time < this.actionPoseUntil) return;
    const moving = Math.abs((this.player.body as Phaser.Physics.Arcade.Body).velocity.x) > 25;
    if (!grounded) {
      this.player.anims.stop();
      this.player.setFrame(3);
    } else if (moving) {
      this.player.anims.play('white-cat-run', true);
    } else {
      this.player.anims.play('white-cat-idle', true);
    }
  }

  private updateLanternLight(time: number) {
    const x = this.player.x + this.facing * 37;
    const y = this.player.y - 100;
    const pulse = this.reducedMotion ? 1 : 0.9 + Math.sin(time * 0.003) * 0.1;
    this.lanternGlow.clear().setPosition(x, y);
    this.lanternGlow.fillStyle(0xffbf61, 0.045 * pulse);
    this.lanternGlow.fillCircle(0, 0, 72);
    this.lanternGlow.fillStyle(0xffc96d, 0.095 * pulse);
    this.lanternGlow.fillCircle(0, 0, 38);
    this.lanternGlow.fillStyle(0xffe4a8, 0.18 * pulse);
    this.lanternGlow.fillCircle(0, 0, 15);
  }

  private handleKeyDown(event: KeyboardEvent) {
    if (event.repeat) return;
    if (event.code === 'Tab' && !this.isPaused && !this.hasResolved && this.skillWidgets.length > 0) {
      event.preventDefault();
      const direction = event.shiftKey ? -1 : 1;
      this.skillFocusIndex = (this.skillFocusIndex + direction + this.skillWidgets.length) % this.skillWidgets.length;
      this.updateSkillHud(this.time.now);
      return;
    }
    if (event.code === 'Enter' && this.skillFocusIndex >= 0 && !this.isPaused && !this.hasResolved) {
      event.preventDefault();
      this.activateSkill(this.skillWidgets[this.skillFocusIndex]);
      return;
    }
    if (event.code === 'Escape' && !this.hasResolved) {
      this.isPaused = !this.isPaused;
      this.pausePanel.setVisible(this.isPaused);
      if (this.isPaused) this.physics.world.pause();
      else this.physics.world.resume();
      return;
    }
    if (this.hasResolved && event.code === 'KeyR') {
      const run = createAdventureRun();
      this.registry.set('adventureRun', run);
      this.scene.start('ActionAdventureScene');
      return;
    }
    if (event.code === 'KeyE' && !this.isPaused && !this.hasResolved) this.interactWithGate();
  }

  private activateSkill(widget: SkillWidget) {
    if (this.isPaused || this.hasResolved) return;
    const time = this.time.now;
    if (widget.kind === 'dash') this.dash(time);
    else if (widget.kind === 'slash') this.melee(time);
    else this.castSpell(time);
    this.updateSkillHud(time);
  }

  private interactWithGate() {
    const gateX = LEVEL_WIDTH - 145;
    if (Math.abs(this.player.x - gateX) > 110) return;
    if (!this.enemyDefeated) {
      this.showMessage('守衛仍在阻擋石門', 1_000);
      return;
    }
    this.completeStage();
  }

  private completeStage() {
    if (this.hasResolved) return;
    this.hasResolved = true;
    const profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined) ?? this.profile ?? createAdventureProfile();
    const receipt = recordEncounterVictory(this.run, profile, this.state.playerHealth);
    this.profile = receipt.profile;
    saveAdventureProfile(receipt.profile);
    this.registry.set('adventureProfile', receipt.profile);
    this.registry.set('adventureRun', receipt.run);
    this.cameras.main.fadeOut(330, 7, 10, 16);
    this.time.delayedCall(330, () => {
      if (receipt.run.status === 'victory') {
        this.scene.start('RunSummaryScene');
      } else {
        this.registry.set('adventureRun', advanceAdventure(receipt.run));
        this.scene.start('ActionAdventureScene');
      }
    });
  }

  private finishRunDefeat() {
    if (this.hasResolved) return;
    this.hasResolved = true;
    this.registry.set('adventureRun', recordAdventureDefeat(this.run));
    this.time.delayedCall(320, () => this.scene.start('RunSummaryScene'));
  }

  private showMessage(message: string, duration: number) {
    this.messageText.setText(message).setAlpha(1);
    this.tweens.killTweensOf(this.messageText);
    this.tweens.add({ targets: this.messageText, alpha: { from: 1, to: 0 }, delay: duration, duration: 220 });
  }
}
