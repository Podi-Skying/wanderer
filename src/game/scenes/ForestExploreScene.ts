import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { createAdventureRun, type AdventureRun } from '../systems/adventure';
import {
  explorerScaleAt,
  facingFromInput,
  FOREST_GATE,
  isNearForestGate,
  moveExplorer,
  type ExplorerFacing,
  type ExplorerPoint,
} from '../systems/exploration';
import { addText, drawPanel, SERIF } from '../ui/draw';
import { drawHeartIcon } from '../ui/hud-icons';

const FACING_TEXTURE: Record<ExplorerFacing, string> = {
  front: 'white-cat-front',
  left: 'white-cat-left',
  right: 'white-cat-right',
  back: 'white-cat-back',
};

type DirectionKeys = Record<'W' | 'A' | 'S' | 'D', Phaser.Input.Keyboard.Key>;

export class ForestExploreScene extends Phaser.Scene {
  private position: ExplorerPoint = { x: 640, y: 580 };
  private facing: ExplorerFacing = 'back';
  private cursors!: Phaser.Types.Input.Keyboard.CursorKeys;
  private movementKeys!: DirectionKeys;
  private playerSprite!: Phaser.GameObjects.Image;
  private playerShadow!: Phaser.GameObjects.Ellipse;
  private lanternGlow!: Phaser.GameObjects.Graphics;
  private gateHalo!: Phaser.GameObjects.Arc;
  private promptPanel!: Phaser.GameObjects.Container;
  private hasLaunchedBattle = false;
  private reducedMotion = false;

  constructor() {
    super('ForestExploreScene');
  }

  create() {
    const run = (this.registry.get('adventureRun') as AdventureRun | undefined) ?? createAdventureRun();
    this.registry.set('adventureRun', run);
    this.position = { x: 640, y: 580 };
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    this.add.image(GAME_WIDTH / 2, GAME_HEIGHT / 2, 'forest-passage')
      .setDisplaySize(GAME_WIDTH, GAME_HEIGHT)
      .setDepth(-20);
    const veil = this.add.graphics().setDepth(-19);
    veil.fillStyle(0x0a1120, 0.14);
    veil.fillRect(0, 0, GAME_WIDTH, GAME_HEIGHT);
    veil.fillStyle(0x11171d, 0.24);
    veil.fillRect(0, 0, GAME_WIDTH, 135);
    veil.fillStyle(0x11171d, 0.19);
    veil.fillRect(0, 540, GAME_WIDTH, 180);

    this.createHud(run);
    this.createGateLight();
    this.createTraveler();
    this.createControlHints();
    this.createGatePrompt();

    this.cursors = this.input.keyboard!.createCursorKeys();
    this.movementKeys = this.input.keyboard!.addKeys('W,A,S,D') as DirectionKeys;
    this.input.keyboard!.on('keydown', this.handleInteraction, this);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      this.input.keyboard?.off('keydown', this.handleInteraction, this);
    });
    this.input.keyboard!.addCapture([
      Phaser.Input.Keyboard.KeyCodes.UP,
      Phaser.Input.Keyboard.KeyCodes.DOWN,
      Phaser.Input.Keyboard.KeyCodes.LEFT,
      Phaser.Input.Keyboard.KeyCodes.RIGHT,
    ]);
    this.cameras.main.fadeIn(360, 8, 13, 17);
  }

  update(_time: number, delta: number) {
    const x = Number(this.cursors.right.isDown || this.movementKeys.D.isDown)
      - Number(this.cursors.left.isDown || this.movementKeys.A.isDown);
    const y = Number(this.cursors.down.isDown || this.movementKeys.S.isDown)
      - Number(this.cursors.up.isDown || this.movementKeys.W.isDown);
    const input = { x, y };
    const moving = x !== 0 || y !== 0;

    if (moving) {
      this.position = moveExplorer(this.position, input, delta);
      this.facing = facingFromInput(input) ?? this.facing;
      this.playerSprite.setTexture(FACING_TEXTURE[this.facing]);
    }

    this.syncTraveler(moving, _time);
    const closeToGate = isNearForestGate(this.position);
    this.promptPanel.setVisible(closeToGate);

  }

  private handleInteraction(event: KeyboardEvent) {
    if (!isNearForestGate(this.position) || this.hasLaunchedBattle) return;
    if (event.code === 'KeyE' || event.code === 'Enter') this.enterBattle();
  }

  private createHud(run: AdventureRun) {
    drawPanel(this, 28, 22, 296, 91, 0x10191e, 0.9, 15).setDepth(4);
    addText(this, 52, 38, '霧林之門', 19, '#f2e6cf', { fontFamily: SERIF, fontStyle: '600' }).setDepth(5);
    addText(this, 250, 40, `${run.stageIndex + 1} / 5`, 14, '#e7c987', {
      fontFamily: SERIF, align: 'right',
    }).setOrigin(1, 0).setDepth(5);
    addText(this, 79, 74, `${run.playerHealth} / ${run.maxPlayerHealth}`, 14, '#f1e7d0', {
      fontFamily: SERIF, fontStyle: '600',
    }).setDepth(5);
    const graphics = this.add.graphics().setDepth(5);
    drawHeartIcon(graphics, 57, 83, 8, 0xe49a87);
    graphics.fillStyle(0x334145, 1);
    graphics.fillRoundedRect(53, 99, 249, 6, 3);
    graphics.fillStyle(0xb97665, 1);
    graphics.fillRoundedRect(53, 99, Math.max(0, 249 * run.playerHealth / run.maxPlayerHealth), 6, 3);

    drawPanel(this, 884, 27, 368, 58, 0x10191e, 0.82, 14).setDepth(4);
    addText(this, 916, 47, '沿微光前行', 16, '#e7d9bc', { fontFamily: SERIF }).setDepth(5);
    addText(this, 1_218, 47, '探索', 14, '#d6bd84', { fontFamily: SERIF, align: 'right' })
      .setOrigin(1, 0).setDepth(5);
  }

  private createGateLight() {
    this.gateHalo = this.add.circle(FOREST_GATE.x, FOREST_GATE.y - 12, 18, 0xf4c66e, 0.23)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDepth(1);
    const rune = this.add.graphics().setPosition(FOREST_GATE.x, FOREST_GATE.y - 12).setDepth(2);
    rune.lineStyle(1.5, 0xf5d697, 0.55);
    rune.strokeCircle(0, 0, 24);
    rune.lineBetween(-29, 0, -18, 0);
    rune.lineBetween(18, 0, 29, 0);
    rune.fillStyle(0xf5d697, 0.76);
    rune.fillPoints([{ x: 0, y: -4 }, { x: 4, y: 0 }, { x: 0, y: 4 }, { x: -4, y: 0 }], true);
    if (!this.reducedMotion) {
      this.tweens.add({ targets: this.gateHalo, alpha: { from: 0.13, to: 0.46 }, scale: { from: 0.84, to: 1.2 }, duration: 2_100, yoyo: true, repeat: -1 });
    }
  }

  private createTraveler() {
    this.playerShadow = this.add.ellipse(this.position.x, this.position.y, 76, 21, 0x070c12, 0.52)
      .setDepth(this.position.y - 2);
    this.playerSprite = this.add.image(this.position.x, this.position.y, FACING_TEXTURE[this.facing])
      .setOrigin(0.5, 1)
      .setDisplaySize(154, 220)
      .setDepth(this.position.y + 1);
    this.lanternGlow = this.add.graphics().setBlendMode(Phaser.BlendModes.ADD).setDepth(this.position.y + 2);
    this.syncTraveler(false, 0);
  }

  private createControlHints() {
    drawPanel(this, 26, 572, 226, 125, 0x10191e, 0.84, 14).setDepth(4);
    const key = (x: number, y: number, label: string) => {
      const keyPanel = drawPanel(this, x, y, 27, 25, 0x263337, 0.96, 6).setDepth(5);
      keyPanel.lineStyle(1, 0xddc58f, 0.2);
      keyPanel.strokeRoundedRect(x, y, 27, 25, 6);
      addText(this, x + 13.5, y + 12.5, label, 15, '#f1e3c5', {
        fontFamily: SERIF, align: 'center',
      }).setOrigin(0.5).setDepth(6);
    };
    key(61, 587, '↑');
    key(32, 614, '←');
    key(61, 614, '↓');
    key(90, 614, '→');
    addText(this, 132, 591, '方向鍵移動', 13, '#e3d5b8', { fontFamily: SERIF }).setDepth(6);
    addText(this, 132, 613, 'W A S D', 12, '#aca999', { fontFamily: SERIF }).setDepth(6);
    const ePanel = drawPanel(this, 132, 642, 28, 28, 0x62482c, 0.96, 6).setDepth(5);
    ePanel.lineStyle(1, 0xf0c777, 0.72);
    ePanel.strokeRoundedRect(132, 642, 28, 28, 6);
    addText(this, 146, 656, 'E', 15, '#ffedc8', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5).setDepth(6);
    addText(this, 168, 648, '互動', 13, '#e3d5b8', { fontFamily: SERIF }).setDepth(6);
  }

  private createGatePrompt() {
    const root = this.add.container(FOREST_GATE.x, FOREST_GATE.y - 76).setDepth(900).setVisible(false);
    const panel = this.add.graphics();
    panel.fillStyle(0x10191e, 0.94);
    panel.fillRoundedRect(-126, -20, 252, 42, 12);
    panel.lineStyle(1.5, 0xf0c777, 0.78);
    panel.strokeRoundedRect(-126, -20, 252, 42, 12);
    panel.fillStyle(0xf0c777, 0.22);
    panel.fillRoundedRect(-115, -12, 26, 26, 6);
    const key = addText(this, -102, 1, 'E', 15, '#ffe8b0', { fontFamily: SERIF, fontStyle: '600', align: 'center' }).setOrigin(0.5);
    const label = addText(this, 10, 1, '進入森林試煉', 15, '#f2e6cf', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    root.add([panel, key, label]);
    this.promptPanel = root;
  }

  private syncTraveler(moving: boolean, time: number) {
    const scale = explorerScaleAt(this.position.y);
    const spriteHeight = 220 * scale;
    const bob = this.reducedMotion ? 0 : moving ? Math.abs(Math.sin(time * 0.018)) * 3 : Math.sin(time * 0.0024) * 1.2;
    this.playerSprite
      .setPosition(this.position.x, this.position.y + bob)
      .setDisplaySize(spriteHeight * (656 / 599), spriteHeight)
      .setDepth(this.position.y + 1);
    this.playerShadow
      .setPosition(this.position.x, this.position.y - 1)
      .setSize(76 * scale, 21 * scale)
      .setDepth(this.position.y - 2);

    const lanternOffset = this.facing === 'left' ? -33 : 33;
    this.lanternGlow.clear().setPosition(this.position.x + lanternOffset, this.position.y - spriteHeight * 0.52);
    this.lanternGlow.fillStyle(0xffb94e, 0.035);
    this.lanternGlow.fillCircle(0, 0, 52 * scale);
    this.lanternGlow.fillStyle(0xffc867, 0.08);
    this.lanternGlow.fillCircle(0, 0, 30 * scale);
    this.lanternGlow.fillStyle(0xffe0a1, 0.16);
    this.lanternGlow.fillCircle(0, 0, 12 * scale);
    this.lanternGlow.setDepth(this.position.y + 2);
  }

  private enterBattle() {
    if (this.hasLaunchedBattle) return;
    this.hasLaunchedBattle = true;
    this.cameras.main.fadeOut(280, 8, 13, 17);
    this.time.delayedCall(280, () => this.scene.start('BattleScene'));
  }
}
