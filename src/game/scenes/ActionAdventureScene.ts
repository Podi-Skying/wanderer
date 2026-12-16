import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { ENCOUNTERS, type EnemyDefinition } from '../data/enemies';
import {
  advanceAdventure,
  clearAdventureCheckpoint,
  createAdventureProfile,
  createAdventureRun,
  recordAdventureDefeat,
  recordEncounterVictory,
  loadAdventureProfile,
  saveAdventureProfile,
  saveAdventureCheckpoint,
  unlockQSkill,
  unlockStoryChapter,
  STONE_GATE_CHAPTER_ID,
  type AdventureProfile,
  type AdventureRun,
} from '../systems/adventure';
import {
  ACTION_RULES,
  createActionCombatState,
  damageEnemy,
  damagePlayer,
  drainLantern,
  lanternLightRadius,
  regenerateLantern,
  refillLantern,
  restoreLanternEnergy,
  trySpendLantern,
  type ActionCombatState,
} from '../systems/actionCombat';
import { addText, COLORS, drawPanel, SERIF } from '../ui/draw';
import { canJumpFromGroundGrace, cutJumpVelocity, hasBufferedJump } from '../data/actionTuning';

const LEVEL_WIDTH = 2_800;
const FLOOR_TOP = 620;
const HERO_SCALE = 0.23;
const PARALLAX = { far: 0.1, mid: 0.4, gameplay: 1, foreground: 1.2 } as const;
const LAMP_STAND_X = 360;

type KeyMap = Record<'A' | 'D' | 'LEFT' | 'RIGHT' | 'SPACE' | 'W' | 'UP' | 'X' | 'C' | 'Q' | 'V' | 'SHIFT' | 'R', Phaser.Input.Keyboard.Key>;
type GamepadActions = Record<'jump' | 'dash' | 'melee' | 'starfire' | 'qSkill' | 'interact' | 'pause' | 'raiseLantern', boolean>;

function pressed(...keys: Phaser.Input.Keyboard.Key[]) {
  return keys.some((key) => Phaser.Input.Keyboard.JustDown(key));
}

interface LampShardPickup {
  display: Phaser.GameObjects.Container;
  energy: number;
}

interface VeiledPlatform {
  centerX: number;
  topY: number;
  collider: Phaser.Physics.Arcade.Image;
  art: Phaser.GameObjects.Graphics;
  revealed: boolean;
}

export class ActionAdventureScene extends Phaser.Scene {
  private run!: AdventureRun;
  private profile!: AdventureProfile;
  private encounter!: EnemyDefinition;
  private state!: ActionCombatState;
  private keys!: KeyMap;
  private previousGamepadActions: GamepadActions = {
    jump: false, dash: false, melee: false, starfire: false,
    qSkill: false, interact: false, pause: false, raiseLantern: false,
  };
  private player!: Phaser.Physics.Arcade.Sprite;
  private platforms!: Phaser.Physics.Arcade.StaticGroup;
  private groundPlatforms!: Phaser.Physics.Arcade.StaticGroup;
  private veiledPlatforms: VeiledPlatform[] = [];
  private enemy!: Phaser.GameObjects.Image;
  private enemyShadow!: Phaser.GameObjects.Ellipse;
  private enemyAura!: Phaser.GameObjects.Ellipse;
  private healthCandles!: Phaser.GameObjects.Graphics;
  private lanternIndicator!: Phaser.GameObjects.Graphics;
  private starSandIcon!: Phaser.GameObjects.Graphics;
  private starSandText!: Phaser.GameObjects.Text;
  private bossNameText: Phaser.GameObjects.Text | null = null;
  private bossHealthBar: Phaser.GameObjects.Graphics | null = null;
  private gatePromptText!: Phaser.GameObjects.Text;
  private lampStandPromptText!: Phaser.GameObjects.Text;
  private tutorialHint!: Phaser.GameObjects.Text;
  private enemyTelegraph!: Phaser.GameObjects.Graphics;
  private enemyShell!: Phaser.GameObjects.Graphics;
  private lampShardDrops: LampShardPickup[] = [];
  private messageText!: Phaser.GameObjects.Text;
  private lanternGlow!: Phaser.GameObjects.Image;
  private playerRimGlow!: Phaser.GameObjects.Graphics;
  private lampStand!: Phaser.GameObjects.Container;
  private gateGlow!: Phaser.GameObjects.Arc;
  private pausePanel!: Phaser.GameObjects.Container;
  private projectile: Phaser.GameObjects.Arc | null = null;
  private projectileDirection = 1;
  private starfireProjectile: Phaser.GameObjects.Arc | null = null;
  private starfireDirection = 1;
  private enemyProjectile: Phaser.GameObjects.Arc | null = null;
  private enemyProjectileDirection = -1;
  private reducedMotion = false;
  private lanternRaised = false;
  private usingGamepad = false;
  private lampHintShown = false;
  private shellHintShown = false;
  private enemyShellBroken = false;
  private enemyShellExposureMs = 0;
  private facing = 1;
  private jumpCount = 0;
  private lastGroundedAt = 0;
  private jumpBufferedAt = Number.NEGATIVE_INFINITY;
  private actionPoseUntil = 0;
  private nextMeleeAt = 0;
  private nextStarfireAt = 0;
  private nextSpellAt = 0;
  private nextDashAt = 0;
  private invulnerableUntil = 0;
  private playerKnockbackUntil = 0;
  private enemyKnockbackVelocity = 0;
  private meleeComboCount = 0;
  private lastMeleeHitAt = Number.NEGATIVE_INFINITY;
  private hitStopUntil = 0;
  private enemyNextAttackAt = 1_000;
  private enemyWindupUntil = 0;
  private enemyPatrolDirection = -1;
  private isPaused = false;
  private enemyDefeated = false;
  private hasResolved = false;

  constructor() {
    super('ActionAdventureScene');
  }

  preload() {
    if (!this.textures.exists('white-cat-action')) {
      this.load.spritesheet('white-cat-action', 'assets/characters/white-cat-wanderer/action-atlas.png', {
        frameWidth: 512,
        frameHeight: 512,
      });
    }
  }

  create() {
    this.veiledPlatforms = [];
    this.lampShardDrops = [];
    this.previousGamepadActions = {
      jump: false, dash: false, melee: false, starfire: false,
      qSkill: false, interact: false, pause: false, raiseLantern: false,
    };
    this.lanternRaised = false;
    this.usingGamepad = false;
    this.lampHintShown = false;
    this.shellHintShown = false;
    this.enemyShellBroken = false;
    this.enemyShellExposureMs = 0;
    this.enemyKnockbackVelocity = 0;
    this.meleeComboCount = 0;
    this.lastMeleeHitAt = Number.NEGATIVE_INFINITY;
    this.enemyDefeated = false;
    this.hasResolved = false;
    this.isPaused = false;
    this.hitStopUntil = 0;
    this.jumpCount = 0;
    this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
    this.nextMeleeAt = 0;
    this.nextStarfireAt = 0;
    this.nextSpellAt = 0;
    this.nextDashAt = 0;
    this.invulnerableUntil = 0;
    this.playerKnockbackUntil = 0;
    this.run = (this.registry.get('adventureRun') as AdventureRun | undefined) ?? createAdventureRun();
    this.profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined) ?? loadAdventureProfile();
    this.registry.set('adventureRun', this.run);
    this.registry.set('adventureProfile', this.profile);
    this.encounter = ENCOUNTERS[this.run.stageIndex] ?? ENCOUNTERS[0];
    this.enemyNextAttackAt = this.time.now + this.encounter.attackIntervalMs;
    this.state = createActionCombatState(this.run.playerHealth, this.encounter.maxHealth);
    if (this.run.checkpoint) {
      this.state = {
        ...this.state,
        lanternEnergy: Phaser.Math.Clamp(this.run.checkpoint.lanternEnergy, 0, this.state.maxLanternEnergy),
      };
    }
    this.lastGroundedAt = this.time.now;
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    this.createLanternGlowTexture();
    this.createBackground();
    this.createPlatformTexture();
    this.platforms = this.physics.add.staticGroup();
    this.groundPlatforms = this.physics.add.staticGroup();
    this.createLevelGeometry();
    this.createGate();
    this.createLampStand();
    this.createEnemy();
    this.createPlayer();
    this.createHud();
    this.showMessage(this.run.stageIndex === 0
      ? '霧林邊境　・　通往「停在第一千夜的沙城」的第一夜'
      : `${this.encounter.areaName}　・　說書人未能說完的故事`, 2_700);
    this.createPausePanel();
    this.createAnimations();
    this.updateHud();

    this.keys = this.input.keyboard!.addKeys('A,D,LEFT,RIGHT,SPACE,W,UP,X,C,Q,V,SHIFT,R') as KeyMap;
    this.input.keyboard!.on('keydown', this.handleKeyDown, this);
    this.input.keyboard!.on('keyup', this.handleKeyUp, this);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      this.input.keyboard?.off('keydown', this.handleKeyDown, this);
      this.input.keyboard?.off('keyup', this.handleKeyUp, this);
      this.projectile?.destroy();
      this.projectile = null;
      this.starfireProjectile?.destroy();
      this.starfireProjectile = null;
      this.enemyProjectile?.destroy();
      this.enemyProjectile = null;
      this.lampShardDrops.forEach(({ display }) => display.destroy());
      this.lampShardDrops = [];
    });

    this.cameras.main.setBounds(0, 0, LEVEL_WIDTH, GAME_HEIGHT);
    this.cameras.main.startFollow(this.player, true, 0.09, 0.08);
    this.cameras.main.setFollowOffset(-160, 5);
    this.cameras.main.fadeIn(350, 7, 10, 16);
  }

  update(time: number, delta: number) {
    const padActions = this.readGamepadActions();
    if (padActions.pad && (Object.values(padActions.current).some(Boolean)
      || Math.abs(padActions.pad.leftStick.x) > 0.25 || Math.abs(padActions.pad.leftStick.y) > 0.25)) {
      this.usingGamepad = true;
    }
    if (padActions.justPressed.pause && !this.hasResolved) this.togglePause();
    if (this.isPaused || this.hasResolved || time < this.hitStopUntil) return;

    const body = this.player.body as Phaser.Physics.Arcade.Body;
    const pad = padActions.pad;
    const left = this.keys.A.isDown || this.keys.LEFT.isDown || Boolean(pad?.left) || (pad?.leftStick.x ?? 0) < -0.25;
    const right = this.keys.D.isDown || this.keys.RIGHT.isDown || Boolean(pad?.right) || (pad?.leftStick.x ?? 0) > 0.25;
    const direction = Number(right) - Number(left);
    const grounded = body.blocked.down || body.touching.down || body.onFloor();
    if (grounded) {
      this.jumpCount = 0;
      this.lastGroundedAt = time;
    }

    if (direction !== 0) {
      this.facing = direction;
      if (time >= this.actionPoseUntil && time >= this.playerKnockbackUntil) {
        body.setVelocityX(direction * ACTION_RULES.walkSpeed);
      }
    } else if (time >= this.actionPoseUntil && time >= this.playerKnockbackUntil) {
      body.setVelocityX(body.velocity.x * 0.82);
    }
    this.player.setFlipX(this.facing < 0);

    if (pressed(this.keys.SPACE, this.keys.W, this.keys.UP) || padActions.justPressed.jump) this.jumpBufferedAt = time;
    if (hasBufferedJump(this.jumpBufferedAt, time)) {
      const canUseGroundJump = this.jumpCount === 0 && canJumpFromGroundGrace(grounded, this.lastGroundedAt, time);
      if (canUseGroundJump || this.jumpCount < 2) {
        this.jump(canUseGroundJump);
        this.jumpBufferedAt = Number.NEGATIVE_INFINITY;
      }
    }
    if (pressed(this.keys.SHIFT) || padActions.justPressed.dash) this.dash(time);
    if (pressed(this.keys.X) || padActions.justPressed.melee) this.melee(time);
    if (pressed(this.keys.C) || padActions.justPressed.starfire) this.castStarfire(time);
    if (pressed(this.keys.Q) || padActions.justPressed.qSkill) this.castQSkill(time);
    if (padActions.justPressed.interact) this.interactWithGate();

    this.lanternRaised = (this.keys.V.isDown || padActions.current.raiseLantern) && this.state.lanternEnergy > 0;
    this.state = this.lanternRaised ? drainLantern(this.state, delta) : regenerateLantern(this.state, delta);
    this.updateEnemy(time, delta);
    this.updateProjectile(delta);
    this.updateEnemyProjectile(delta, time);
    this.updateLampShardPickups();
    this.updatePlayerPose(time, grounded);
    this.updateLanternLight(time);
    this.updateVeiledPlatforms();
    this.updateEnemyShell(delta);
    this.updateHud();

    if (this.player.y > GAME_HEIGHT + 120) this.takeDamage(ACTION_RULES.fallDamage, time, true);
  }

  private createBackground() {
    for (let segment = 0; segment < 4; segment += 1) {
      const backdrop = this.add.image(GAME_WIDTH / 2 + segment * GAME_WIDTH, GAME_HEIGHT / 2, 'forest-passage')
        .setDisplaySize(GAME_WIDTH, GAME_HEIGHT)
        .setTint(0x9ca9b4)
        .setScrollFactor(PARALLAX.far)
        .setDepth(-30);
      if (segment % 2 === 1) backdrop.setFlipX(true);
    }

    const midForest = this.add.graphics().setScrollFactor(PARALLAX.mid).setDepth(-18);
    for (let x = -220; x < LEVEL_WIDTH + 240; x += 430) {
      const variation = Math.floor((x + 220) / 430) % 3;
      const crownY = 145 + variation * 24;
      midForest.fillStyle(0x182434, 0.28);
      midForest.fillEllipse(x - 40, crownY, 260, 126);
      midForest.fillEllipse(x + 66, crownY - 24, 226, 118);
      midForest.fillEllipse(x + 142, crownY + 10, 196, 94);
      midForest.lineStyle(23 + variation * 3, 0x172331, 0.34);
      midForest.beginPath();
      midForest.moveTo(x + 20, 568);
      midForest.lineTo(x - 18, 434);
      midForest.lineTo(x + 5, 320);
      midForest.lineTo(x - 58, 228);
      midForest.strokePath();
      midForest.beginPath();
      midForest.moveTo(x + 2, 330);
      midForest.lineTo(x + 76, 250);
      midForest.lineTo(x + 132, 184);
      midForest.strokePath();
      midForest.beginPath();
      midForest.moveTo(x - 39, 263);
      midForest.lineTo(x - 108, 206);
      midForest.lineTo(x - 144, 157);
      midForest.strokePath();
      midForest.lineStyle(2, 0x667367, 0.16);
      midForest.lineBetween(x + 11, 382, x + 31, 304);
      midForest.lineBetween(x + 38, 290, x + 88, 233);
    }

    const farMist = this.add.ellipse(GAME_WIDTH / 2, 455, 1_100, 98, 0x9ba5bd, 0.1)
      .setBlendMode(Phaser.BlendModes.SCREEN).setScrollFactor(PARALLAX.far).setDepth(-8);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: farMist, alpha: { from: 0.07, to: 0.16 }, duration: 4_200, yoyo: true, repeat: -1 });
    }
    this.createForegroundLayer();
  }

  private createLanternGlowTexture() {
    if (this.textures.exists('lantern-soft-glow')) return;
    const texture = this.textures.createCanvas('lantern-soft-glow', 256, 256);
    if (!texture) return;
    const context = texture.getContext();
    const gradient = context.createRadialGradient(128, 128, 0, 128, 128, 128);
    gradient.addColorStop(0, 'rgba(255, 220, 151, 0.32)');
    gradient.addColorStop(0.18, 'rgba(255, 198, 111, 0.2)');
    gradient.addColorStop(0.48, 'rgba(249, 183, 97, 0.075)');
    gradient.addColorStop(0.78, 'rgba(237, 172, 92, 0.022)');
    gradient.addColorStop(1, 'rgba(237, 172, 92, 0)');
    context.fillStyle = gradient;
    context.fillRect(0, 0, 256, 256);
    texture.refresh();
  }

  private createForegroundLayer() {
    const foreground = this.add.graphics().setScrollFactor(PARALLAX.foreground).setDepth(12);
    foreground.fillStyle(0x0b121c, 0.26);
    foreground.fillEllipse(640, 724, 1_520, 56);
    for (let x = -40; x < LEVEL_WIDTH + 80; x += 240) {
      const variation = Math.floor((x + 40) / 240) % 3;
      const baseY = 704 + variation * 5;
      const tint = variation === 1 ? 0x34423a : 0x263a38;
      foreground.lineStyle(3, tint, 0.32);
      foreground.lineBetween(x, baseY + 20, x - 12, baseY - 1);
      foreground.lineBetween(x - 9, baseY + 12, x - 25, baseY + 4);
      foreground.lineBetween(x - 3, baseY + 8, x + 8, baseY - 7);
      foreground.lineBetween(x + 8, baseY + 18, x + 24, baseY + 9);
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
    this.addPlatform(1_150, 560, 145, 24, false, true);
    this.addPlatform(1_585, 490, 230, 18);
    this.addPlatform(1_855, 490, 218, 18);
    this.addPlatform(2_235, 490, 180, 18);
    this.addPlatform(2_570, 490, 150, 18);
    this.physics.world.setBoundsCollision(true, true, true, false);
  }

  private addPlatform(centerX: number, topY: number, width: number, height: number, ground = false, veiled = false) {
    const platformY = topY + height / 2;
    const group = ground ? this.groundPlatforms : this.platforms;
    const platform = group.create(centerX, platformY, 'forest-platform') as Phaser.Physics.Arcade.Image;
    platform.setDisplaySize(width, height).setDepth(-1).setVisible(false);
    platform.setScrollFactor(PARALLAX.gameplay);
    platform.refreshBody();
    const art = this.drawPlatformArt(centerX, topY, width, height, ground);
    if (veiled) {
      (platform.body as Phaser.Physics.Arcade.StaticBody).enable = false;
      art.setAlpha(0);
      this.veiledPlatforms.push({ centerX, topY, collider: platform, art, revealed: false });
    }
  }

  private drawPlatformArt(centerX: number, topY: number, width: number, height: number, ground: boolean) {
    const left = centerX - width / 2;
    const right = centerX + width / 2;
    const art = this.add.graphics().setScrollFactor(PARALLAX.gameplay).setDepth(-0.5);
    const capDepth = Math.min(ground ? 18 : 9, height);
    const stoneTones = [0x323849, 0x3a3e50, 0x2e3745, 0x414153];

    if (ground) {
      art.fillStyle(0x13201f, 0.91);
      art.fillPoints([
        { x: left, y: topY }, { x: right, y: topY },
        { x: right, y: topY + 37 }, { x: right - width * 0.08, y: topY + 54 },
        { x: right - width * 0.18, y: topY + 47 }, { x: right - width * 0.31, y: topY + height },
        { x: left + width * 0.74, y: topY + height - 10 }, { x: left + width * 0.61, y: topY + 62 },
        { x: left + width * 0.48, y: topY + height - 4 }, { x: left + width * 0.32, y: topY + 56 },
        { x: left + width * 0.17, y: topY + height - 15 }, { x: left + width * 0.08, y: topY + 46 },
        { x: left, y: topY + 34 },
      ], true);
      art.fillStyle(0x536758, 0.8);
      art.fillRect(left, topY, width, 7);
      art.lineStyle(1.5, 0xa0a984, 0.5);
      art.lineBetween(left, topY, right, topY);
      art.lineStyle(2, 0x20352f, 0.68);
      for (let rootX = left + 86; rootX < right - 50; rootX += 210) {
        const span = 35 + (Math.floor(rootX / 210) % 3) * 10;
        art.lineBetween(rootX, topY + 20, rootX - 10, topY + span);
        art.lineBetween(rootX - 10, topY + span, rootX + 22, topY + span + 16);
        art.lineBetween(rootX + 22, topY + span + 16, rootX + 48, topY + span + 11);
        art.fillStyle(0x4e6656, 0.5);
        art.fillEllipse(rootX + 8, topY + 2, 26, 5);
        art.fillEllipse(rootX + 24, topY + 3, 18, 4);
      }
      art.fillStyle(0x8a77a5, 0.44);
      for (let flowerX = left + 150; flowerX < right - 80; flowerX += 360) {
        art.fillCircle(flowerX, topY + 3, 2);
        art.fillCircle(flowerX + 5, topY + 2, 1.4);
      }
      return art;
    }

    // The collision remains rectangular, while the drawn underside breaks into natural rock and roots.
    const underside = [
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
    let tileIndex = 0;
    for (let tileX = left; tileX < right; tileIndex += 1) {
      const tileWidth = Math.min(58 + (tileIndex % 2) * 17, right - tileX);
      const inset = tileIndex === 0 ? 0 : 2;
      const tileLeft = tileX + inset;
      const tileRight = Math.min(right, tileX + tileWidth - 1);
      const lipY = topY;
      const lowerY = Math.min(topY + capDepth, lipY + 8);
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
    for (let mossX = left + 26; mossX < right - 18; mossX += 104) {
      const mossWidth = 24;
      art.lineBetween(mossX, topY + 1, mossX + mossWidth, topY + 1);
      art.fillStyle(0x647c70, 0.64);
      art.fillEllipse(mossX + 5, topY + 2, 11, 4);
      art.fillEllipse(mossX + mossWidth - 4, topY + 2, 12, 4);
    }

    if (ground) {
      art.lineStyle(2, 0x111722, 0.74);
      for (let seamX = left + 145; seamX < right; seamX += 263) {
        art.lineBetween(seamX, topY + capDepth + 4, seamX - 7, Math.min(topY + height - 8, topY + capDepth + 32));
        art.lineBetween(seamX - 7, topY + capDepth + 32, seamX + 5, Math.min(topY + height - 6, topY + capDepth + 46));
      }
    }
    return art;
  }

  private createGate() {
    const gateX = LEVEL_WIDTH - 145;
    const gate = this.add.graphics().setScrollFactor(PARALLAX.gameplay).setDepth(3);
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
      .setBlendMode(Phaser.BlendModes.ADD).setScrollFactor(PARALLAX.gameplay).setDepth(2);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: this.gateGlow, alpha: { from: 0.16, to: 0.42 }, scale: { from: 0.85, to: 1.16 }, duration: 2_300, yoyo: true, repeat: -1 });
    }
  }

  private createLampStand() {
    this.lampStand = this.add.container(LAMP_STAND_X, FLOOR_TOP).setScrollFactor(PARALLAX.gameplay).setDepth(4);
    const glow = this.add.circle(0, -65, 58, 0xf1c66d, 0.1).setBlendMode(Phaser.BlendModes.ADD);
    const stand = this.add.graphics();
    stand.fillStyle(0x22222b, 0.98);
    stand.fillPoints([
      { x: -12, y: -5 }, { x: -8, y: -53 }, { x: -4, y: -65 },
      { x: 4, y: -65 }, { x: 8, y: -53 }, { x: 12, y: -5 },
    ], true);
    stand.lineStyle(2, 0xc6a568, 0.82);
    stand.lineBetween(-20, -7, 20, -7);
    stand.lineBetween(-14, -49, 14, -49);
    stand.fillStyle(0x6b5130, 0.98);
    stand.fillRoundedRect(-15, -78, 30, 26, 7);
    stand.lineStyle(2, 0xffdfa0, 0.9);
    stand.strokeRoundedRect(-15, -78, 30, 26, 7);
    stand.lineStyle(2, 0xc6a568, 0.9);
    stand.beginPath();
    stand.arc(0, -80, 10, 180, 360, false);
    stand.strokePath();
    stand.fillStyle(0xffd779, 0.98);
    stand.fillTriangle(0, -98, -5, -81, 5, -81);
    this.lampStand.add([glow, stand]);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: glow, alpha: { from: 0.08, to: 0.17 }, scale: { from: 0.94, to: 1.08 }, duration: 2_200, yoyo: true, repeat: -1 });
    }
  }

  private createEnemy() {
    const sentinel = this.encounter.id === 'stone-gate-sentinel';
    const enemyX = sentinel ? LEVEL_WIDTH - 380 : 2_170;
    const texture = this.textures.exists(this.encounter.spriteTexture) ? this.encounter.spriteTexture : 'forest-goblin-model';
    const accent = sentinel ? 0xc6a568 : this.encounter.id === 'mist-hound' ? 0x91c6d3
      : this.encounter.id === 'ash-thief' ? 0xb28acb
        : this.encounter.id === 'ancient-guardian' ? 0xb99870 : 0xc77c77;
    this.enemyAura = this.add.ellipse(enemyX, FLOOR_TOP - 86, 150, 188, accent, 0.11)
      .setBlendMode(Phaser.BlendModes.ADD).setScrollFactor(PARALLAX.gameplay).setDepth(3);
    this.enemyShadow = this.add.ellipse(enemyX, FLOOR_TOP - 3, 106, 22, 0x08090c, 0.7)
      .setScrollFactor(PARALLAX.gameplay).setDepth(4);
    const hound = this.encounter.id === 'mist-hound';
    const giant = sentinel || this.encounter.id === 'ancient-guardian';
    this.enemy = this.add.image(enemyX, FLOOR_TOP, texture)
      .setOrigin(0.5, 1).setDisplaySize(giant ? 248 : hound ? 186 : 166, giant ? 248 : hound ? 142 : 174)
      .setScrollFactor(PARALLAX.gameplay).setDepth(6);
    if ((this.encounter.id === 'ash-thief' || this.encounter.id === 'night-goblin') && !sentinel) this.enemy.setTint(0xaaa0b6);
    if (hound) this.enemy.setTint(0x9599b4);
    if (this.encounter.id === 'ancient-guardian') this.enemy.setTint(0xa69a87);
    this.enemy.setFlipX(true);
    this.enemyTelegraph = this.add.graphics().setScrollFactor(PARALLAX.gameplay).setDepth(5);
    this.enemyShell = this.add.graphics().setScrollFactor(PARALLAX.gameplay).setDepth(7);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: this.enemy, scaleY: { from: this.enemy.scaleY, to: this.enemy.scaleY * 1.035 }, duration: 1_450, yoyo: true, repeat: -1 });
      this.tweens.add({ targets: this.enemyAura, alpha: { from: 0.07, to: 0.19 }, scaleX: { from: 0.95, to: 1.08 }, duration: 1_900, yoyo: true, repeat: -1 });
    }
  }

  private createPlayer() {
    this.player = this.physics.add.sprite(this.run.checkpoint?.x ?? 155, this.run.checkpoint?.y ?? FLOOR_TOP, 'white-cat-action', 0)
      .setOrigin(0.5, 1).setScale(HERO_SCALE).setScrollFactor(PARALLAX.gameplay).setDepth(8);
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
    this.playerRimGlow = this.add.graphics().setBlendMode(Phaser.BlendModes.SCREEN)
      .setScrollFactor(PARALLAX.gameplay).setDepth(7);
    this.lanternGlow = this.add.image(this.player.x, this.player.y - 70, 'lantern-soft-glow')
      .setBlendMode(Phaser.BlendModes.ADD).setScrollFactor(PARALLAX.gameplay).setDepth(9);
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
    this.healthCandles = this.add.graphics().setScrollFactor(0).setDepth(100);
    this.lanternIndicator = this.add.graphics().setScrollFactor(0).setDepth(100);
    this.starSandIcon = this.add.graphics().setScrollFactor(0).setDepth(100);
    this.starSandIcon.fillStyle(COLORS.energy, 0.96);
    this.starSandIcon.fillPoints([
      { x: 40, y: 107 }, { x: 43, y: 115 }, { x: 51, y: 118 }, { x: 43, y: 121 },
      { x: 40, y: 129 }, { x: 37, y: 121 }, { x: 29, y: 118 }, { x: 37, y: 115 },
    ], true);
    this.starSandIcon.lineStyle(1.5, 0xffefc4, 0.9);
    this.starSandIcon.strokeCircle(40, 118, 11);
    this.starSandText = addText(this, 58, 117, `${this.profile.starSand}`, 14, '#e5e0d5', {
      fontFamily: SERIF, align: 'left',
    }).setOrigin(0, 0.5).setScrollFactor(0).setDepth(100);
    this.gatePromptText = addText(this, LEVEL_WIDTH - 145, FLOOR_TOP - 138, 'E　穿越石門', 15, '#f1c66d', {
      fontFamily: SERIF, align: 'center',
      shadow: { color: '#111722', blur: 8, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5, 1).setScrollFactor(PARALLAX.gameplay).setDepth(13).setVisible(false);
    this.lampStandPromptText = addText(this, LAMP_STAND_X, FLOOR_TOP - 116, 'E　添燈・記錄旅途', 14, '#f1c66d', {
      fontFamily: SERIF, align: 'center',
      shadow: { color: '#111722', blur: 8, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5, 1).setScrollFactor(PARALLAX.gameplay).setDepth(13).setVisible(false);
    this.tutorialHint = addText(this, GAME_WIDTH / 2, GAME_HEIGHT - 44, '', 15, '#e5e0d5', {
      fontFamily: SERIF, align: 'center',
      shadow: { color: '#111722', blur: 8, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5).setScrollFactor(0).setDepth(100).setAlpha(0);
    this.messageText = addText(this, GAME_WIDTH / 2, GAME_HEIGHT - 88, '', 15, '#f3e7d1', {
      fontFamily: SERIF, align: 'center',
      shadow: { color: '#111722', blur: 8, fill: true, offsetX: 0, offsetY: 2 },
    }).setOrigin(0.5).setScrollFactor(0).setDepth(101).setAlpha(0);

    if (this.encounter.isBoss) {
      this.bossNameText = addText(this, GAME_WIDTH / 2, 24, this.encounter.name, 16, '#e5e0d5', {
        fontFamily: SERIF, align: 'center',
        shadow: { color: '#111722', blur: 8, fill: true, offsetX: 0, offsetY: 2 },
      }).setOrigin(0.5, 0).setScrollFactor(0).setDepth(100);
      this.bossHealthBar = this.add.graphics().setScrollFactor(0).setDepth(100);
    }

    this.showTutorialHint('controls-first-journey', 'A / D 或方向鍵移動　・　Space 跳躍');
    this.updateHud();
  }

  private showTutorialHint(id: string, text: string) {
    const key = `thousand-nights-hint-${id}`;
    try {
      if (window.localStorage.getItem(key) === '1') return;
    } catch {
      // Keep the tutorial available when browser storage is disabled.
    }
    this.tweens.killTweensOf(this.tutorialHint);
    this.tutorialHint.setText(text).setAlpha(1);
    this.tweens.add({
      targets: this.tutorialHint,
      alpha: 0,
      delay: 3_600,
      duration: 700,
      onComplete: () => {
        try {
          window.localStorage.setItem(key, '1');
        } catch {
          // The hint still fades if browser storage is disabled.
        }
      },
    });
  }

  private drawHealthCandles() {
    this.healthCandles.clear();
    const candleHealth = this.state.playerHealth / (this.state.maxPlayerHealth / 5);
    for (let index = 0; index < 5; index += 1) {
      const x = 32 + index * 25;
      const fill = Phaser.Math.Clamp(candleHealth - index, 0, 1);
      this.healthCandles.fillStyle(0x343543, 0.82);
      this.healthCandles.fillRoundedRect(x + 3, 48, 11, 22, 3);
      if (fill > 0) {
        this.healthCandles.fillStyle(0xb96f72, 0.35 + fill * 0.65);
        this.healthCandles.fillRoundedRect(x + 3, 48 + 22 * (1 - fill), 11, 22 * fill, 3);
        this.healthCandles.fillStyle(0xe7b875, 0.88 * fill);
        this.healthCandles.fillTriangle(x + 8.5, 34, x + 4, 47, x + 13, 47);
        this.healthCandles.fillStyle(0xffefc4, 0.82 * fill);
        this.healthCandles.fillEllipse(x + 8.5, 44, 3, 7);
      }
      this.healthCandles.fillStyle(0xd8c9ab, 0.48);
      this.healthCandles.fillRect(x + 2, 69, 13, 2);
    }
  }

  private drawLanternIndicator() {
    this.lanternIndicator.clear();
    const ratio = Phaser.Math.Clamp(this.state.lanternEnergy / this.state.maxLanternEnergy, 0, 1);
    const bodyColor = ratio > 0.2 ? COLORS.energy : COLORS.red;
    this.lanternIndicator.lineStyle(1.6, 0xc6a568, 0.86);
    this.lanternIndicator.strokeRoundedRect(33, 83, 15, 19, 4);
    this.lanternIndicator.lineBetween(36, 82, 36, 78);
    this.lanternIndicator.lineBetween(45, 82, 45, 78);
    this.lanternIndicator.lineBetween(36, 78, 45, 78);
    this.lanternIndicator.fillStyle(bodyColor, 0.9);
    this.lanternIndicator.fillRoundedRect(36, 87 + 11 * (1 - ratio), 9, 11 * ratio, 2);
    this.lanternIndicator.fillStyle(0x252b48, 0.94);
    this.lanternIndicator.fillRoundedRect(56, 89, 88, 5, 3);
    this.lanternIndicator.fillStyle(bodyColor, 0.95);
    this.lanternIndicator.fillRoundedRect(56, 89, 88 * ratio, 5, 3);
  }

  private updateHud() {
    this.drawHealthCandles();
    this.drawLanternIndicator();
    const starSandCount = `${this.profile.starSand}`;
    if (this.starSandText.text !== starSandCount) this.starSandText.setText(starSandCount);
    const gateX = LEVEL_WIDTH - 145;
    const nearGate = Math.abs(this.player.x - gateX) <= 110;
    const nearLampStand = Math.abs(this.player.x - LAMP_STAND_X) <= 92 && Math.abs(this.player.y - FLOOR_TOP) <= 78;
    const gatePrompt = this.usingGamepad ? '↑　穿越石門' : 'E　穿越石門';
    if (this.gatePromptText.text !== gatePrompt) this.gatePromptText.setText(gatePrompt);
    this.gatePromptText.setVisible(this.enemyDefeated && nearGate && !nearLampStand);
    const lampPrompt = this.usingGamepad ? '↑　添燈・記錄旅途' : 'E　添燈・記錄旅途';
    if (this.lampStandPromptText.text !== lampPrompt) this.lampStandPromptText.setText(lampPrompt);
    this.lampStandPromptText.setVisible(nearLampStand);
    if (nearLampStand && !this.lampHintShown) {
      this.lampHintShown = true;
      this.showTutorialHint('lantern-and-hidden-path', '按住 V 舉燈　・　燈光會喚醒沙文平台');
    }
    if (this.bossHealthBar) {
      this.drawMeter(
        this.bossHealthBar,
        GAME_WIDTH / 2 - 128,
        51,
        256,
        5,
        this.state.enemyHealth / this.state.maxEnemyHealth,
        0xb64f62,
      );
      const bossName = this.enemyDefeated ? `${this.encounter.name}　・　已擊退` : this.encounter.name;
      if (this.bossNameText?.text !== bossName) this.bossNameText?.setText(bossName);
    }
  }

  private drawMeter(graphics: Phaser.GameObjects.Graphics, x: number, y: number, width: number, height: number, ratio: number, color: number) {
    graphics.clear();
    graphics.fillStyle(COLORS.panelRaised, 0.76);
    graphics.fillRoundedRect(x, y, width, height, height / 2);
    graphics.fillStyle(color, 0.98);
    graphics.fillRoundedRect(x, y, Math.max(0, width * Phaser.Math.Clamp(ratio, 0, 1)), height, height / 2);
  }

  private createPausePanel() {
    this.pausePanel = this.add.container(0, 0).setScrollFactor(0).setDepth(200).setVisible(false);
    const veil = this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, 0x07090d, 0.68);
    const centerX = GAME_WIDTH / 2;
    const centerY = GAME_HEIGHT / 2;
    const panel = drawPanel(this, centerX - 292, centerY - 132, 584, 264, COLORS.panel, 0.98, 18);
    const title = addText(this, centerX, centerY - 91, '旅途暫歇', 28, '#e5e0d5', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const primaryHelp = addText(this, centerX, centerY - 32, 'A / D 移動　・　Space 跳躍　・　E 通過石門　｜　左搖桿移動　・　A 跳躍　・　方向鍵上互動', 13, '#e5e0d5', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const skillHelp = addText(this, centerX, centerY + 9, 'Shift / LB 閃避　・　X / X 提燈斬　・　C / Y 星火　・　Q / B 提燈爆炎（首夜頭目解鎖）', 13, '#c6c4bc', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const lanternHelp = addText(this, centerX, centerY + 48, 'V / RT 舉燈　・　照亮夜殼與隱藏沙文平台', 13, '#c6c4bc', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const hint = addText(this, centerX, centerY + 91, 'Esc / Start 繼續旅程', 15, '#f1c66d', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    this.pausePanel.add([veil, panel, title, primaryHelp, skillHelp, lanternHelp, hint]);
  }

  private jump(fromGround: boolean) {
    if (fromGround) this.jumpCount = 0;
    if (!fromGround && this.jumpCount >= 2) return;
    this.jumpCount += 1;
    this.player.setVelocityY(this.jumpCount === 1 ? ACTION_RULES.jumpVelocity : ACTION_RULES.doubleJumpVelocity);
    this.actionPoseUntil = this.time.now + ACTION_RULES.jumpActionPoseMs;
    this.player.anims.stop();
    this.player.setFrame(3);
  }

  private dash(time: number) {
    if (time < this.nextDashAt) return;
    this.nextDashAt = time + ACTION_RULES.dashCooldownMs;
    this.invulnerableUntil = time + ACTION_RULES.dashInvulnerabilityMs;
    this.actionPoseUntil = time + ACTION_RULES.dashDurationMs;
    this.player.setVelocityX(this.facing * ACTION_RULES.dashSpeed);
    this.player.anims.stop();
    this.player.setFrame(3);
    if (!this.reducedMotion) this.cameras.main.shake(90, 0.0018);
    this.showMessage('迅影閃避', 460);
  }

  private melee(time: number) {
    if (time < this.nextMeleeAt || this.enemyDefeated) return;
    this.nextMeleeAt = time + ACTION_RULES.meleeCooldownMs;
    this.actionPoseUntil = time + ACTION_RULES.meleeActionPoseMs;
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
    if (inFront && inRange) this.hitEnemy(ACTION_RULES.meleeDamage, '提燈斬命中', true);
  }

  private castStarfire(time: number) {
    if (time < this.nextStarfireAt || this.enemyDefeated) return;
    const result = trySpendLantern(this.state, ACTION_RULES.starfireCost);
    if (!result.spent) {
      this.showMessage('燈火不足，無法凝聚星火', 900);
      return;
    }
    this.state = result.state;
    this.nextStarfireAt = time + ACTION_RULES.starfireCooldownMs;
    this.actionPoseUntil = time + ACTION_RULES.jumpActionPoseMs;
    this.player.anims.stop();
    this.player.setFrame(5);
    this.starfireProjectile?.destroy();
    this.starfireDirection = this.facing;
    this.starfireProjectile = this.add.circle(this.player.x + this.facing * 50, this.player.y - 90, 11, 0xffd779, 0.97)
      .setBlendMode(Phaser.BlendModes.ADD).setDepth(13);
    this.starfireProjectile.setStrokeStyle(2, 0xfff1ba, 0.96);
    this.showMessage('星火', 450);
  }

  private castQSkill(time: number) {
    if (!this.profile.qSkillUnlocked) {
      this.showMessage('提燈爆炎尚未解鎖　・　擊敗首夜頭目', 1_000);
      return;
    }
    if (time < this.nextSpellAt || this.enemyDefeated) return;
    const result = trySpendLantern(this.state, ACTION_RULES.spellCost);
    if (!result.spent) {
      this.showMessage('燈火不足，無法引燃提燈爆炎', 1_100);
      return;
    }
    this.state = result.state;
    this.nextSpellAt = time + ACTION_RULES.spellCooldownMs;
    this.actionPoseUntil = time + 300;
    this.player.anims.stop();
    this.player.setFrame(5);
    this.projectile?.destroy();
    this.projectileDirection = this.facing;
    this.projectile = this.add.circle(this.player.x + this.facing * 50, this.player.y - 90, 17, 0xd7b4ff, 0.94)
      .setBlendMode(Phaser.BlendModes.ADD).setDepth(13);
    this.projectile.setStrokeStyle(3, 0xf0dcff, 0.94);
    this.showMessage('提燈爆炎', 500);
  }

  private updateProjectile(delta: number) {
    const scaledDelta = Math.min(delta, 50) / 1_000;
    if (this.projectile) {
      this.projectile.x += this.projectileDirection * 620 * scaledDelta;
      if (!this.enemyDefeated && Math.abs(this.projectile.x - this.enemy.x) <= 58) {
        this.projectile.destroy();
        this.projectile = null;
        this.hitEnemy(ACTION_RULES.spellDamage, '提燈爆炎命中');
        return;
      } else if (this.projectile && (this.projectile.x < 0 || this.projectile.x > LEVEL_WIDTH)) {
        this.projectile.destroy();
        this.projectile = null;
      }
    }

    if (this.starfireProjectile) {
      this.starfireProjectile.x += this.starfireDirection * 720 * scaledDelta;
      if (!this.enemyDefeated && Math.abs(this.starfireProjectile.x - this.enemy.x) <= 54) {
        this.starfireProjectile.destroy();
        this.starfireProjectile = null;
        this.hitEnemy(ACTION_RULES.starfireDamage, '星火命中');
      } else if (this.starfireProjectile && (this.starfireProjectile.x < 0 || this.starfireProjectile.x > LEVEL_WIDTH)) {
        this.starfireProjectile.destroy();
        this.starfireProjectile = null;
      }
    }
  }

  private hitEnemy(amount: number, message: string, meleeHit = false) {
    if (this.enemyDefeated) return;
    if (!this.enemyShellBroken) {
      this.showMessage('提燈照破夜殼後才能傷害它', 900);
      return;
    }
    this.state = damageEnemy(this.state, amount);
    this.state = restoreLanternEnergy(this.state, ACTION_RULES.lanternEnergyOnHit);
    if (meleeHit) {
      this.meleeComboCount = this.time.now - this.lastMeleeHitAt <= 1_050 ? (this.meleeComboCount % 3) + 1 : 1;
      this.lastMeleeHitAt = this.time.now;
    }
    this.enemyKnockbackVelocity = this.facing * ACTION_RULES.enemyKnockbackSpeed;
    this.applyHitStop(meleeHit && this.meleeComboCount === 3 ? ACTION_RULES.comboThirdHitStopMs : ACTION_RULES.hitStopMs);
    this.enemy.setTintFill(0xffd9c6);
    this.time.delayedCall(90, () => this.enemy?.clearTint());
    if (!this.reducedMotion) this.cameras.main.shake(100, 0.0025);
    this.showMessage(`${message}　-${amount}`, 760);
    let victoryRewardMessage = '';
    if (this.state.enemyHealth <= 0) {
      this.enemyDefeated = true;
      if (this.encounter.id === 'stone-gate-sentinel') {
        const qWasLocked = !this.profile.qSkillUnlocked;
        const chapterWasLocked = !this.profile.unlockedChapters.includes(STONE_GATE_CHAPTER_ID);
        this.profile = unlockQSkill(this.profile);
        this.profile = unlockStoryChapter(this.profile, STONE_GATE_CHAPTER_ID);
        this.registry.set('adventureProfile', this.profile);
        saveAdventureProfile(this.profile);
        victoryRewardMessage = `${qWasLocked ? '　・　Q 提燈爆炎已解鎖' : ''}${chapterWasLocked ? '　・　篇章「石門之息」已獲得' : ''}`;
      }
      this.enemyWindupUntil = 0;
      this.enemyTelegraph.clear();
      this.gateGlow.setFillStyle(0xffd77f, 0.66);
      this.enemyProjectile?.destroy();
      this.enemyProjectile = null;
      this.dropLampShards();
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
      this.showMessage(`敵人倒下，燈屑散落在地${victoryRewardMessage}`, 2_400);
    }
  }

  private applyHitStop(durationMs: number) {
    this.hitStopUntil = Math.max(this.hitStopUntil, this.time.now + durationMs);
    this.physics.world.pause();
    this.time.delayedCall(durationMs, () => {
      if (this.time.now < this.hitStopUntil) return;
      this.hitStopUntil = 0;
      if (this.sys.isActive() && !this.isPaused) this.physics.world.resume();
    });
  }

  private updateEnemy(time: number, delta: number) {
    if (this.enemyDefeated) return;
    if (Math.abs(this.enemyKnockbackVelocity) > 0.5) {
      const step = Math.min(delta, 50);
      const velocityBeforeDeceleration = this.enemyKnockbackVelocity;
      this.enemy.x += this.enemyKnockbackVelocity * step / 1_000;
      const deceleration = ACTION_RULES.enemyKnockbackDeceleration * step / 1_000;
      this.enemyKnockbackVelocity = Math.abs(velocityBeforeDeceleration) <= deceleration
        ? 0
        : velocityBeforeDeceleration - Math.sign(velocityBeforeDeceleration) * deceleration;
      this.enemyShadow.x = this.enemy.x;
      this.enemyAura.x = this.enemy.x;
      return;
    }
    const distance = this.enemy.x - this.player.x;
    const id = this.encounter.id;
    const windupRange = id === 'ash-thief' ? 430 : id === 'stone-gate-sentinel' ? 340 : 300;
    if (this.enemyWindupUntil === 0 && time >= this.enemyNextAttackAt && Math.abs(distance) < windupRange) {
      const windup = id === 'mist-hound' ? 470 : id === 'ancient-guardian' || id === 'stone-gate-sentinel' ? 960 : 730;
      this.enemyWindupUntil = time + windup;
      this.enemy.setTint(id === 'mist-hound' ? 0xb5e7ef : id === 'ash-thief' ? 0xd8a4ea : 0xe08d7d);
    }

    if (this.enemyWindupUntil > 0) {
      const direction = Math.sign(this.player.x - this.enemy.x) || -1;
      const reach = id === 'ash-thief' ? 310 : id === 'mist-hound' ? 180 : id === 'ancient-guardian' ? 230 : id === 'stone-gate-sentinel' ? 250 : 132;
      const color = id === 'mist-hound' ? 0x8dd9e5 : id === 'ash-thief' ? 0xc48ee9 : id === 'ancient-guardian' ? 0xf28c70 : id === 'stone-gate-sentinel' ? 0xd7bd7e : 0xe17870;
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
          const attackRange = id === 'ancient-guardian' ? 226 : id === 'stone-gate-sentinel' ? 250 : id === 'mist-hound' ? 178 : 140;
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

  private dropLampShards() {
    for (let index = 0; index < 3; index += 1) {
      const x = this.enemy.x + (index - 1) * 38;
      const y = FLOOR_TOP - 24 - (index === 1 ? 12 : 0);
      const display = this.add.container(x, y).setDepth(11);
      const aura = this.add.ellipse(0, 0, 30, 35, 0x82d8d0, 0.16).setBlendMode(Phaser.BlendModes.ADD);
      const shard = this.add.graphics();
      shard.fillStyle(0x85d8cf, 0.96);
      shard.fillPoints([
        { x: 0, y: -14 }, { x: 9, y: -3 }, { x: 5, y: 13 },
        { x: -6, y: 10 }, { x: -10, y: -3 },
      ], true);
      shard.lineStyle(2, 0xe0fff0, 0.96);
      shard.strokePoints([
        { x: 0, y: -14 }, { x: 9, y: -3 }, { x: 5, y: 13 },
        { x: -6, y: 10 }, { x: -10, y: -3 },
      ], true);
      shard.lineStyle(1, 0xefffea, 0.68);
      shard.lineBetween(0, -11, -1, 8);
      display.add([aura, shard]);
      this.lampShardDrops.push({ display, energy: 10 });
      if (!this.reducedMotion) {
        this.tweens.add({ targets: display, y: y - 12, scaleX: { from: 0.92, to: 1.06 }, duration: 620 + index * 90, yoyo: true, repeat: -1 });
      }
    }
  }

  private updateLampShardPickups() {
    for (let index = this.lampShardDrops.length - 1; index >= 0; index -= 1) {
      const pickup = this.lampShardDrops[index];
      if (Phaser.Math.Distance.Between(this.player.x, this.player.y - 55, pickup.display.x, pickup.display.y) > 54) continue;
      this.state = restoreLanternEnergy(this.state, pickup.energy);
      this.lampShardDrops.splice(index, 1);
      this.tweens.killTweensOf(pickup.display);
      this.tweens.add({
        targets: pickup.display, alpha: 0, scale: 0.24, y: pickup.display.y - 22, duration: 220,
        onComplete: () => pickup.display.destroy(),
      });
      this.showMessage(`拾獲燈屑 +${pickup.energy} 燈火`, 1_100);
    }
  }

  private takeDamage(amount: number, time: number, fell = false) {
    if (time < this.invulnerableUntil || this.hasResolved) return;
    this.invulnerableUntil = time + ACTION_RULES.invulnerabilityMs;
    this.applyHitStop(ACTION_RULES.hitStopMs);
    this.state = damagePlayer(this.state, amount);
    this.run.playerHealth = this.state.playerHealth;
    if (fell) {
      this.player.setPosition(Math.max(155, this.cameras.main.scrollX + 120), FLOOR_TOP);
      this.player.setVelocity(0, 0);
      this.showMessage('旅人被提燈的微光帶回小徑', 1_200);
    } else {
      this.player.setTintFill(0xff8f7e);
      this.time.delayedCall(130, () => this.player?.clearTint());
      this.playerKnockbackUntil = time + ACTION_RULES.playerKnockbackDurationMs;
      this.player.setVelocityX(-this.facing * ACTION_RULES.playerKnockbackSpeed);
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
    const x = this.player.x + this.facing * 24;
    const y = this.player.y - 70;
    const pulse = this.reducedMotion ? 1 : 0.9 + Math.sin(time * 0.003) * 0.1;
    const radius = lanternLightRadius(this.state.lanternEnergy, this.lanternRaised);
    this.playerRimGlow.clear().setPosition(this.player.x, this.player.y - 50);
    this.playerRimGlow.fillStyle(0xcfe1f2, 0.055);
    this.playerRimGlow.fillEllipse(0, 0, 78, 112);
    this.playerRimGlow.lineStyle(2, 0xe8f1fa, 0.28);
    this.playerRimGlow.strokeEllipse(0, 0, 60, 98);
    this.lanternGlow.setPosition(x, y).setDisplaySize(radius * 2, radius * 2).setAlpha(pulse);
  }

  private updateVeiledPlatforms() {
    if (!this.lanternRaised) return;
    const radius = lanternLightRadius(this.state.lanternEnergy, true);
    const lightX = this.player.x + this.facing * 24;
    const lightY = this.player.y - 70;
    for (const platform of this.veiledPlatforms) {
      if (platform.revealed) continue;
      const distance = Phaser.Math.Distance.Between(lightX, lightY, platform.centerX, platform.topY);
      if (distance > radius) continue;
      platform.revealed = true;
      (platform.collider.body as Phaser.Physics.Arcade.StaticBody).enable = true;
      platform.collider.refreshBody();
      this.tweens.add({ targets: platform.art, alpha: 1, duration: 260 });
      this.showMessage('燈光喚醒了沙文平台', 1_100);
    }
  }

  private updateEnemyShell(delta: number) {
    if (this.enemyShellBroken || this.enemyDefeated) return;
    const lightX = this.player.x + this.facing * 24;
    const lightY = this.player.y - 70;
    const distance = Phaser.Math.Distance.Between(lightX, lightY, this.enemy.x, this.enemy.y - 84);
    const inLantern = this.lanternRaised && distance <= lanternLightRadius(this.state.lanternEnergy, true);
    this.enemyShellExposureMs = inLantern
      ? Math.min(ACTION_RULES.shellBreakLightMs, this.enemyShellExposureMs + Math.min(delta, 100))
      : 0;
    if (distance < 400 && !this.shellHintShown) {
      this.shellHintShown = true;
      this.showTutorialHint('break-the-night-shell', '舉燈持續照亮敵人　・　1.2 秒可擊碎夜殼');
    }
    const progress = this.enemyShellExposureMs / ACTION_RULES.shellBreakLightMs;
    const centerY = this.enemy.y - 86;
    this.enemyShell.clear();
    this.enemyShell.fillStyle(0x9fc5e5, 0.05 + progress * 0.12);
    this.enemyShell.fillEllipse(this.enemy.x, centerY, 122, 154);
    this.enemyShell.lineStyle(2, 0xadd2ec, 0.35 + progress * 0.5);
    this.enemyShell.strokeEllipse(this.enemy.x, centerY, 112, 146);
    if (inLantern) {
      this.enemyShell.lineStyle(3, 0xffe4a8, 0.94);
      this.enemyShell.beginPath();
      this.enemyShell.arc(this.enemy.x, centerY, 57, -90, -90 + progress * 360, false);
      this.enemyShell.strokePath();
    }
    if (progress >= 1) {
      this.enemyShellBroken = true;
      this.enemyShell.clear().setVisible(false);
      this.showMessage('夜殼碎裂　・　敵人已能受傷', 1_350);
    }
  }

  private readGamepadActions() {
    const pad = this.input.gamepad?.pad1;
    const current: GamepadActions = {
      jump: Boolean(pad?.A),
      dash: (pad?.L1 ?? 0) > 0.45,
      melee: Boolean(pad?.X),
      starfire: Boolean(pad?.Y),
      qSkill: Boolean(pad?.B),
      interact: Boolean(pad?.up),
      pause: Boolean(pad?.buttons[9]?.pressed),
      raiseLantern: Boolean(pad?.buttons[7]?.pressed),
    };
    const justPressed = Object.fromEntries(
      Object.entries(current).map(([name, down]) => [name, down && !this.previousGamepadActions[name as keyof GamepadActions]]),
    ) as GamepadActions;
    this.previousGamepadActions = current;
    return { current, justPressed, pad };
  }

  private handleKeyDown(event: KeyboardEvent) {
    if (event.repeat) return;
    if (import.meta.env.DEV && event.code === 'F1') {
      event.preventDefault();
      const world = this.physics.world;
      if (!world.debugGraphic) world.createDebugGraphic();
      world.drawDebug = !world.drawDebug;
      world.debugGraphic.setVisible(world.drawDebug);
      if (!world.drawDebug) world.debugGraphic.clear();
      return;
    }
    this.usingGamepad = false;
    if (event.code === 'Escape' && !this.hasResolved) {
      this.togglePause();
      return;
    }
    if (this.hasResolved && event.code === 'KeyR') {
      clearAdventureCheckpoint();
      const run = createAdventureRun();
      this.registry.set('adventureRun', run);
      this.scene.start('NightScene');
      return;
    }
    if (event.code === 'KeyE' && !this.isPaused && !this.hasResolved) this.interactWithGate();
  }

  private togglePause() {
    this.isPaused = !this.isPaused;
    this.pausePanel.setVisible(this.isPaused);
    if (this.isPaused) this.physics.world.pause();
    else this.physics.world.resume();
  }

  private handleKeyUp(event: KeyboardEvent) {
    if (event.code !== 'Space' && event.code !== 'KeyW' && event.code !== 'ArrowUp') return;
    const body = this.player.body as Phaser.Physics.Arcade.Body;
    body.setVelocityY(cutJumpVelocity(body.velocity.y));
  }

  private interactWithGate() {
    if (Math.abs(this.player.x - LAMP_STAND_X) <= 92 && Math.abs(this.player.y - FLOOR_TOP) <= 78) {
      this.activateLampStand();
      return;
    }
    const gateX = LEVEL_WIDTH - 145;
    if (Math.abs(this.player.x - gateX) > 110) return;
    if (!this.enemyDefeated) {
      this.showMessage('守衛仍在阻擋石門', 1_000);
      return;
    }
    this.completeStage();
  }

  private activateLampStand() {
    this.state = refillLantern(this.state);
    this.run = {
      ...this.run,
      playerHealth: this.state.playerHealth,
      checkpoint: {
        x: Math.round(this.player.x),
        y: FLOOR_TOP,
        lanternEnergy: this.state.lanternEnergy,
      },
    };
    this.registry.set('adventureRun', this.run);
    this.registry.set('adventureProfile', this.profile);
    saveAdventureProfile(this.profile);
    const saved = saveAdventureCheckpoint(this.run, this.profile);
    this.showMessage(saved ? '燈臺補滿燈火　・　旅途已記錄' : '燈火已補滿　・　無法寫入本機存檔', 1_450);
    this.updateHud();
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
        clearAdventureCheckpoint();
        this.scene.start('RunSummaryScene');
      } else {
        const nextRun = advanceAdventure(receipt.run);
        if (ENCOUNTERS[nextRun.stageIndex]?.id === 'stone-gate-sentinel') {
          nextRun.checkpoint = {
            x: LEVEL_WIDTH - 680,
            y: FLOOR_TOP,
            lanternEnergy: this.state.lanternEnergy,
          };
        }
        this.registry.set('adventureRun', nextRun);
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
