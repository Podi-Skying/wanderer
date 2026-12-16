import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { ENCOUNTERS, ENCOUNTER_REWARDS, type EnemyDefinition } from '../data/enemies';
import {
  advanceAdventure,
  createAdventureRun,
  recordAdventureDefeat,
  recordEncounterVictory,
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
import { addText, drawPanel, SERIF } from '../ui/draw';

const LEVEL_WIDTH = 2_800;
const FLOOR_TOP = 620;
const HERO_SCALE = 0.34;

type KeyMap = Record<'A' | 'D' | 'LEFT' | 'RIGHT' | 'SPACE' | 'W' | 'UP' | 'X' | 'C' | 'SHIFT' | 'R', Phaser.Input.Keyboard.Key>;

function pressed(...keys: Phaser.Input.Keyboard.Key[]) {
  return keys.some((key) => Phaser.Input.Keyboard.JustDown(key));
}

export class ActionAdventureScene extends Phaser.Scene {
  private run!: AdventureRun;
  private encounter!: EnemyDefinition;
  private state!: ActionCombatState;
  private keys!: KeyMap;
  private player!: Phaser.Physics.Arcade.Sprite;
  private platforms!: Phaser.Physics.Arcade.StaticGroup;
  private enemy!: Phaser.GameObjects.Image;
  private enemyShadow!: Phaser.GameObjects.Ellipse;
  private enemyBar!: Phaser.GameObjects.Graphics;
  private healthBar!: Phaser.GameObjects.Graphics;
  private lanternBar!: Phaser.GameObjects.Graphics;
  private healthText!: Phaser.GameObjects.Text;
  private lanternText!: Phaser.GameObjects.Text;
  private enemyNameText!: Phaser.GameObjects.Text;
  private enemyIntentText!: Phaser.GameObjects.Text;
  private objectiveText!: Phaser.GameObjects.Text;
  private messageText!: Phaser.GameObjects.Text;
  private lanternGlow!: Phaser.GameObjects.Graphics;
  private gateGlow!: Phaser.GameObjects.Arc;
  private pausePanel!: Phaser.GameObjects.Container;
  private projectile: Phaser.GameObjects.Arc | null = null;
  private projectileDirection = 1;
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
    this.registry.set('adventureRun', this.run);
    this.encounter = ENCOUNTERS[this.run.stageIndex] ?? ENCOUNTERS[0];
    this.state = createActionCombatState(this.run.playerHealth, this.encounter.maxHealth);
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    this.createBackground();
    this.createPlatformTexture();
    this.platforms = this.physics.add.staticGroup();
    this.createLevelGeometry();
    this.createGate();
    this.createEnemy();
    this.createPlayer();
    this.createHud();
    this.createPausePanel();
    this.createAnimations();
    this.updateHud();

    this.keys = this.input.keyboard!.addKeys('A,D,LEFT,RIGHT,SPACE,W,UP,X,C,SHIFT,R') as KeyMap;
    this.input.keyboard!.on('keydown', this.handleKeyDown, this);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      this.input.keyboard?.off('keydown', this.handleKeyDown, this);
      this.projectile?.destroy();
      this.projectile = null;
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
    this.updatePlayerPose(time, grounded);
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
      trunks.fillStyle(0x0a1016, 0.68);
      trunks.fillPoints([
        { x: x - trunkWidth, y: 0 }, { x: x + trunkWidth, y: 0 },
        { x: x + trunkWidth * 0.55, y: 325 }, { x: x + trunkWidth * 1.6, y: 385 },
        { x: x - trunkWidth * 0.6, y: 358 }, { x: x - trunkWidth * 1.4, y: 430 },
      ], true);
    }

    this.add.rectangle(0, 0, GAME_WIDTH, GAME_HEIGHT, 0x080b11, 0.32)
      .setOrigin(0, 0).setScrollFactor(0).setDepth(-10);
    const farMist = this.add.ellipse(GAME_WIDTH / 2, 455, 1_100, 98, 0x9ba5bd, 0.12)
      .setBlendMode(Phaser.BlendModes.SCREEN).setScrollFactor(0.18).setDepth(-8);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: farMist, alpha: { from: 0.07, to: 0.16 }, duration: 4_200, yoyo: true, repeat: -1 });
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
    this.addPlatform(520, FLOOR_TOP, 1_040, 120);
    this.addPlatform(2_010, FLOOR_TOP, 1_580, 120);
    this.addPlatform(480, 490, 220, 18, false);
    this.addPlatform(865, 490, 245, 18, false);
    this.addPlatform(1_150, 560, 145, 24, false);
    this.addPlatform(1_585, 490, 230, 18, false);
    this.addPlatform(1_855, 490, 218, 18, false);
    this.addPlatform(2_235, 490, 180, 18, false);
    this.addPlatform(2_570, 490, 150, 18, false);
    this.physics.world.setBoundsCollision(true, true, true, false);
  }

  private addPlatform(centerX: number, topY: number, width: number, height: number, collidable = true) {
    const platformY = topY + height / 2;
    const platform = collidable
      ? this.platforms.create(centerX, platformY, 'forest-platform') as Phaser.Physics.Arcade.Image
      : this.add.image(centerX, platformY, 'forest-platform');
    platform.setDisplaySize(width, height).setDepth(-1);
    if (collidable && platform instanceof Phaser.Physics.Arcade.Image) platform.refreshBody();
    const moss = this.add.graphics().setDepth(0);
    moss.fillStyle(0x70806a, 0.58);
    moss.fillRoundedRect(centerX - width / 2 + 14, topY - 2, Math.min(width - 28, 96), 5, 2);
    moss.fillRoundedRect(centerX + width / 2 - Math.min(width - 28, 142), topY - 2, Math.min(width - 28, 128), 4, 2);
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
    this.enemyShadow = this.add.ellipse(enemyX, FLOOR_TOP - 3, 106, 22, 0x08090c, 0.65).setDepth(2);
    const giant = this.encounter.id === 'ancient-guardian';
    this.enemy = this.add.image(enemyX, FLOOR_TOP, texture)
      .setOrigin(0.5, 1).setDisplaySize(giant ? 248 : 150, giant ? 248 : 160).setDepth(6);
    if (this.encounter.id === 'ash-thief' || this.encounter.id === 'night-goblin') this.enemy.setTint(0xb7a2a7);
    this.enemy.setFlipX(true);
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
    this.physics.add.collider(this.player, this.platforms);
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
    drawPanel(this, 26, 22, 330, 92, 0x10151a, 0.9, 14).setScrollFactor(0).setDepth(100);
    addText(this, 48, 33, '旅人', 16, '#d8c9ab', { fontFamily: SERIF }).setScrollFactor(0).setDepth(101);
    this.healthText = addText(this, 311, 33, '', 15, '#f1e8da', { fontFamily: SERIF, align: 'right' })
      .setOrigin(1, 0).setScrollFactor(0).setDepth(101);
    this.healthBar = this.add.graphics().setScrollFactor(0).setDepth(101);
    addText(this, 48, 64, '提燈', 15, '#e2c77f', { fontFamily: SERIF }).setScrollFactor(0).setDepth(101);
    this.lanternText = addText(this, 311, 64, '', 15, '#f2d89e', { fontFamily: SERIF, align: 'right' })
      .setOrigin(1, 0).setScrollFactor(0).setDepth(101);
    this.lanternBar = this.add.graphics().setScrollFactor(0).setDepth(101);

    drawPanel(this, 470, 22, 340, 80, 0x10151a, 0.88, 14).setScrollFactor(0).setDepth(100);
    this.enemyNameText = addText(this, GAME_WIDTH / 2, 29, '', 16, '#e8dfcd', { fontFamily: SERIF, align: 'center' })
      .setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);
    this.enemyBar = this.add.graphics().setScrollFactor(0).setDepth(101);
    this.enemyIntentText = addText(this, GAME_WIDTH / 2, 75, '', 14, '#c6b9a2', { fontFamily: SERIF, align: 'center' })
      .setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);

    drawPanel(this, 936, 22, 318, 56, 0x10151a, 0.84, 12).setScrollFactor(0).setDepth(100);
    addText(this, 1_094, 30, `第 ${this.run.stageIndex + 1} 夜　・　${this.encounter.name}`, 16, '#e7d9bc', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);
    this.objectiveText = addText(this, 1_094, 53, '', 14, '#ddc17e', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);

    drawPanel(this, GAME_WIDTH / 2 - 398, 673, 796, 34, 0x10151a, 0.76, 10).setScrollFactor(0).setDepth(100);
    addText(this, GAME_WIDTH / 2, 680, 'A / D 移動　Space 跳躍　Shift 閃避　X 提燈斬　C 星火　E 互動　Esc 暫停', 14, '#ded2bc', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5, 0).setScrollFactor(0).setDepth(101);
    this.messageText = addText(this, GAME_WIDTH / 2, 615, '', 15, '#f2dfbc', {
      fontFamily: SERIF, align: 'center', backgroundColor: '#11151ab8', padding: { x: 12, y: 7 },
    }).setOrigin(0.5, 1).setScrollFactor(0).setDepth(102).setAlpha(0);
  }

  private createPausePanel() {
    this.pausePanel = this.add.container(0, 0).setScrollFactor(0).setDepth(200).setVisible(false);
    const veil = this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, 0x07090d, 0.68);
    const panel = drawPanel(this, GAME_WIDTH / 2 - 216, GAME_HEIGHT / 2 - 108, 432, 216, 0x141a20, 0.98, 20);
    const title = addText(this, GAME_WIDTH / 2, GAME_HEIGHT / 2 - 58, '旅途暫歇', 30, '#f1e5cf', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    const hint = addText(this, GAME_WIDTH / 2, GAME_HEIGHT / 2 + 4, '按 Esc 繼續　・　R 從本夜重新開始', 15, '#d0c5b3', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    this.pausePanel.add([veil, panel, title, hint]);
  }

  private updateHud() {
    this.healthText.setText(`${Math.ceil(this.state.playerHealth)} / ${this.state.maxPlayerHealth}`);
    this.lanternText.setText(`${Math.floor(this.state.lanternEnergy)} / ${this.state.maxLanternEnergy}`);
    this.drawMeter(this.healthBar, 48, 52, 264, 9, this.state.playerHealth / this.state.maxPlayerHealth, 0xc36f68);
    this.drawMeter(this.lanternBar, 48, 84, 264, 8, this.state.lanternEnergy / this.state.maxLanternEnergy, 0xd7ad5b);
    this.enemyNameText.setText(this.enemyDefeated ? `${this.encounter.name}　・　已擊退` : this.encounter.name);
    this.drawMeter(this.enemyBar, GAME_WIDTH / 2 - 128, 54, 256, 8, this.state.enemyHealth / this.state.maxEnemyHealth, 0xa4585d);
    this.enemyIntentText.setText(this.enemyDefeated
      ? `通往下一夜的石門已甦醒　・　獎勵 ${ENCOUNTER_REWARDS[this.run.stageIndex]} 夜行幣`
      : this.enemyWindupUntil > 0 ? `危險　・　${this.encounter.attackName} 即將落下` : `敵人意圖　・　${this.encounter.attackName}`);
    this.enemyIntentText.setColor(this.enemyWindupUntil > 0 ? '#f08b78' : '#c6b9a2');
    this.objectiveText.setText(this.enemyDefeated ? '前往石門　・　按 E 穿越' : '擊退守衛，喚醒石門');
  }

  private drawMeter(graphics: Phaser.GameObjects.Graphics, x: number, y: number, width: number, height: number, ratio: number, color: number) {
    graphics.clear();
    graphics.fillStyle(0x283138, 0.96);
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
    this.nextDashAt = time + 900;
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
    this.nextMeleeAt = time + 470;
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
    this.nextSpellAt = time + 560;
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
      this.enemy.setAlpha(0.38);
      this.enemyShadow.setAlpha(0.25);
      this.enemyWindupUntil = 0;
      this.gateGlow.setFillStyle(0xffd77f, 0.66);
      this.showMessage('守衛倒下，石門中的燈火亮起', 2_100);
    }
  }

  private updateEnemy(time: number, delta: number) {
    if (this.enemyDefeated) return;
    const distance = this.enemy.x - this.player.x;
    if (this.enemyWindupUntil === 0 && time >= this.enemyNextAttackAt && Math.abs(distance) < 290) {
      this.enemyWindupUntil = time + 730;
      this.enemy.setTint(0xd28b7e);
    }

    if (this.enemyWindupUntil > 0 && time >= this.enemyWindupUntil) {
      if (Math.abs(this.enemy.x - this.player.x) < 142 && Math.abs(this.enemy.y - this.player.y) < 125) {
        this.takeDamage(ACTION_RULES.enemyContactDamage, time);
      }
      this.enemyWindupUntil = 0;
      this.enemyNextAttackAt = time + 1_780;
      this.enemy.clearTint();
    } else if (this.enemyWindupUntil === 0) {
      const close = Math.abs(distance) < 240;
      if (!close) this.enemy.x += this.enemyPatrolDirection * 44 * Math.min(delta, 50) / 1_000;
      if (this.enemy.x < 1_870) this.enemyPatrolDirection = 1;
      if (this.enemy.x > 2_285) this.enemyPatrolDirection = -1;
      this.enemy.setFlipX(this.enemyPatrolDirection > 0);
    }
    this.enemyShadow.x = this.enemy.x;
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
    const profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined) ?? {
      version: 1, currency: 0, completedRuns: 0, bossWins: 0, claimedRewardIds: [],
    };
    const receipt = recordEncounterVictory(this.run, profile, this.state.playerHealth);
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
