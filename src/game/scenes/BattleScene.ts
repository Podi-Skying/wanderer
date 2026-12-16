import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { ENCOUNTERS } from '../data/enemies';
import {
  createAdventureRun,
  recordAdventureDefeat,
  recordEncounterVictory,
  saveAdventureProfile,
  type AdventureProfile,
  type AdventureRun,
} from '../systems/adventure';
import {
  beginEnemyTurn,
  createCombatState,
  playCard,
  resolveEnemyTurn,
  type Card,
  type CombatState,
} from '../systems/combat';
import { addButton, addText, COLORS, drawGoblin, drawPanel, drawTraveler, SERIF } from '../ui/draw';
import {
  drawAttackIcon,
  drawDiscardPileIcon,
  drawDrawPileIcon,
  drawHandCardsIcon,
  drawHeartIcon,
  drawShieldIcon,
  drawStarfireIcon,
} from '../ui/hud-icons';

const CARD_WIDTH = 138;
const CARD_HEIGHT = 166;
const CARD_GAP = 12;

function drawBattlePlaque(scene: Phaser.Scene, x: number, y: number, width: number, height: number, accent = 0xd8bb7e) {
  const frame = scene.add.graphics().setDepth(3);
  frame.fillStyle(0x10191e, 0.91);
  frame.fillRoundedRect(x, y, width, height, 14);
  frame.lineStyle(1.3, accent, 0.58);
  frame.strokeRoundedRect(x, y, width, height, 14);
  frame.lineStyle(1, 0xf0dfb5, 0.13);
  frame.strokeRoundedRect(x + 4, y + 4, width - 8, height - 8, 11);
  frame.lineStyle(2, accent, 0.72);
  const corner = 10;
  frame.lineBetween(x + 12, y + 2, x + 12 + corner, y + 2);
  frame.lineBetween(x + 2, y + 12, x + 2, y + 12 + corner);
  frame.lineBetween(x + width - 12 - corner, y + 2, x + width - 12, y + 2);
  frame.lineBetween(x + width - 2, y + 12, x + width - 2, y + 12 + corner);
  frame.lineBetween(x + 12, y + height - 2, x + 12 + corner, y + height - 2);
  frame.lineBetween(x + 2, y + height - 12 - corner, x + 2, y + height - 12);
  frame.lineBetween(x + width - 12 - corner, y + height - 2, x + width - 12, y + height - 2);
  frame.lineBetween(x + width - 2, y + height - 12 - corner, x + width - 2, y + height - 12);
  return frame;
}

export class BattleScene extends Phaser.Scene {
  private state!: CombatState;
  private run!: AdventureRun;
  private encounter = ENCOUNTERS[0];
  private backdrop!: Phaser.GameObjects.Image | Phaser.GameObjects.Rectangle;
  private sideCanopy!: Phaser.GameObjects.Graphics;
  private mist!: Phaser.GameObjects.Graphics;
  private travelerGlow!: Phaser.GameObjects.Graphics;
  private enemyArt!: Phaser.GameObjects.Container;
  private cardsRoot!: Phaser.GameObjects.Container;
  private cardZones: Phaser.GameObjects.Zone[] = [];
  private cardViews = new Map<string, Phaser.GameObjects.Container>();
  private cardFocusRings = new Map<string, Phaser.GameObjects.Graphics>();
  private targetGraphics!: Phaser.GameObjects.Graphics;
  private dragState: {
    card: Card;
    container: Phaser.GameObjects.Container;
    startX: number;
    startY: number;
    originX: number;
    originY: number;
    dragging: boolean;
  } | null = null;
  private resolvingCardId: string | null = null;
  private statusGraphics!: Phaser.GameObjects.Graphics;
  private playerHealthText!: Phaser.GameObjects.Text;
  private shieldText!: Phaser.GameObjects.Text;
  private energyText!: Phaser.GameObjects.Text;
  private enemyHealthText!: Phaser.GameObjects.Text;
  private enemyNameText!: Phaser.GameObjects.Text;
  private enemyDamageText!: Phaser.GameObjects.Text;
  private enemyIntentNameText!: Phaser.GameObjects.Text;
  private turnText!: Phaser.GameObjects.Text;
  private endTurnButton!: { container: Phaser.GameObjects.Container; hitArea: Phaser.GameObjects.Zone };
  private endTurnDisabled = false;
  private drawPileCountText!: Phaser.GameObjects.Text;
  private discardPileCountText!: Phaser.GameObjects.Text;
  private handCountText!: Phaser.GameObjects.Text;
  private messageText!: Phaser.GameObjects.Text;
  private parallaxTarget = 0;
  private renderedHandKey = '';
  private renderedEnergy = -1;
  private renderedMessage = '';
  private reducedMotion = false;
  private resultShown = false;
  private outcomeRecorded = false;
  private victoryReward = 0;

  constructor() {
    super('BattleScene');
  }

  create() {
    this.run = (this.registry.get('adventureRun') as AdventureRun | undefined) ?? createAdventureRun();
    this.registry.set('adventureRun', this.run);
    this.encounter = ENCOUNTERS[this.run.stageIndex] ?? ENCOUNTERS[0];
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    this.state = createCombatState(
      this.run.deck,
      this.run.seed + this.run.stageIndex * 7_919,
      this.encounter,
      this.run.playerHealth,
    );
    this.createForestBackdrop();
    this.createCharacters();
    this.createHud();
    this.createFireflies();
    this.renderCombatState(true);

    this.input.on('pointermove', (pointer: Phaser.Input.Pointer) => {
      if (!this.reducedMotion) this.parallaxTarget = Phaser.Math.Clamp(pointer.x / GAME_WIDTH - 0.5, -0.5, 0.5);
      this.updateCardDrag(pointer);
    });
    this.input.on('pointerup', this.finishCardPointer, this);
    this.input.keyboard?.on('keydown', (event: KeyboardEvent) => {
      if (event.code === 'Space' || event.key === 'Enter') {
        event.preventDefault();
        this.endPlayerTurn();
        return;
      }
      const handIndex = Number(event.key) - 1;
      if (handIndex >= 0 && handIndex < Math.min(8, this.state.hand.length)) {
        this.playCardById(this.state.hand[handIndex].id);
      }
    });

    const handleVisibility = () => {
      if (document.hidden && this.scene.isActive()) this.scene.pause();
      else if (!document.hidden && this.scene.isPaused()) this.scene.resume();
    };
    document.addEventListener('visibilitychange', handleVisibility);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      document.removeEventListener('visibilitychange', handleVisibility);
      this.input.off('pointerup', this.finishCardPointer, this);
      this.dragState = null;
      this.targetGraphics.clear();
    });
  }

  update(_time: number, delta: number) {
    if (this.state.result !== 'playing') return;
    this.updateParallax();
    this.updateFireflies(delta);
  }

  private createForestBackdrop() {
    this.backdrop = this.textures.exists('forest-passage')
      ? this.add.image(GAME_WIDTH / 2, GAME_HEIGHT / 2, 'forest-passage').setDisplaySize(1_450, 816)
      : this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, 0x172531);
    this.backdrop.setDepth(-20);

    const veil = this.add.graphics().setDepth(-19);
    veil.fillStyle(0x0c1118, 0.38);
    veil.fillRect(0, 0, GAME_WIDTH, GAME_HEIGHT);
    veil.fillStyle(0x11151c, 0.2);
    veil.fillRect(0, 0, GAME_WIDTH, 225);
    veil.fillStyle(0x15151b, 0.46);
    veil.fillRect(0, 470, GAME_WIDTH, 250);

    this.mist = this.add.graphics().setDepth(-8);
    this.mist.fillStyle(0x7e86bd, 0.055);
    this.mist.fillEllipse(620, 448, 1_180, 108);
    this.mist.fillStyle(0xf2c17c, 0.045);
    this.mist.fillEllipse(603, 470, 870, 38);

    this.sideCanopy = this.add.graphics().setDepth(-4);
    this.sideCanopy.fillStyle(0x111a1f, 0.62);
    this.sideCanopy.fillPoints([
      { x: 0, y: 0 }, { x: 172, y: 0 }, { x: 132, y: 25 }, { x: 148, y: 59 },
      { x: 103, y: 47 }, { x: 81, y: 89 }, { x: 52, y: 56 }, { x: 20, y: 73 },
    ], true);
    this.sideCanopy.fillPoints([
      { x: 1_280, y: 0 }, { x: 1_102, y: 0 }, { x: 1_145, y: 30 }, { x: 1_123, y: 56 },
      { x: 1_177, y: 49 }, { x: 1_205, y: 88 }, { x: 1_230, y: 57 }, { x: 1_260, y: 72 },
    ], true);
    this.sideCanopy.fillStyle(0x182329, 0.38);
    this.sideCanopy.fillPoints([
      { x: 0, y: 50 }, { x: 48, y: 62 }, { x: 72, y: 96 }, { x: 94, y: 64 },
      { x: 128, y: 88 }, { x: 165, y: 75 }, { x: 192, y: 113 }, { x: 0, y: 126 },
    ], true);
    this.sideCanopy.fillPoints([
      { x: 1_280, y: 48 }, { x: 1_233, y: 63 }, { x: 1_205, y: 100 }, { x: 1_182, y: 68 },
      { x: 1_155, y: 90 }, { x: 1_116, y: 77 }, { x: 1_090, y: 112 }, { x: 1_280, y: 126 },
    ], true);
  }

  private createCharacters() {
    const traveler = drawTraveler(this, 338, 470);
    this.travelerGlow = traveler.glow;
    if (!this.reducedMotion) {
      this.tweens.add({
        targets: this.travelerGlow,
        alpha: { from: 0.78, to: 0.42 },
        duration: 1_900,
        yoyo: true,
        repeat: -1,
        ease: 'Sine.easeInOut',
      });
      this.tweens.add({ targets: traveler.body, y: 465, duration: 1_700, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }
    this.enemyArt = drawGoblin(this, 930, 397, this.encounter.spriteTexture);
    if (!this.reducedMotion) this.tweens.add({ targets: this.enemyArt, y: 402, duration: 1_300, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
  }

  private createHud() {
    drawBattlePlaque(this, 28, 20, 316, 112);
    drawBattlePlaque(this, 480, 20, 320, 112, 0xf0c777);
    drawBattlePlaque(this, 936, 20, 316, 112, 0xc59bbf);
    drawBattlePlaque(this, 24, 536, 118, 124, 0xb99c68);
    drawBattlePlaque(this, 1_138, 536, 118, 124, 0xb6a2ce);
    this.statusGraphics = this.add.graphics().setDepth(4);
    this.targetGraphics = this.add.graphics().setDepth(8).setVisible(false);

    addText(this, 54, 39, '提燈旅人', 20, '#f2e6cf', { fontFamily: SERIF, fontStyle: '600' }).setDepth(5);
    this.playerHealthText = addText(this, 82, 76, '', 15, '#f1e7d0', { fontFamily: SERIF, fontStyle: '600' }).setDepth(5);
    this.shieldText = addText(this, 264, 76, '', 15, '#b4ddce', { fontFamily: SERIF, fontStyle: '600' }).setDepth(5);

    this.turnText = addText(this, 640, 35, '', 13, '#d9c391', { fontFamily: SERIF, align: 'center' })
      .setOrigin(0.5).setDepth(5);
    this.energyText = addText(this, 650, 68, '', 25, '#ffe0a0', {
      fontFamily: SERIF,
      fontStyle: '600',
    }).setOrigin(0, 0.5).setDepth(5);

    this.enemyNameText = addText(this, 960, 39, this.encounter.name, 20, '#f2e6cf', {
      fontFamily: SERIF,
      fontStyle: '600',
    }).setDepth(5);
    this.enemyHealthText = addText(this, 1_220, 43, '', 14, '#f1e7d0', {
      fontFamily: SERIF, align: 'right', fontStyle: '600',
    }).setOrigin(1, 0).setDepth(5);
    this.enemyDamageText = addText(this, 1_218, 91, '', 21, '#f2d5a9', {
      fontFamily: SERIF, fontStyle: '600', align: 'right',
    }).setOrigin(1, 0.5).setDepth(5);
    this.enemyIntentNameText = addText(this, 1_000, 96, '', 13, '#d8c8af', { fontFamily: SERIF }).setDepth(5);
    this.drawPileCountText = addText(this, 112, 582, '', 18, '#efe4ca', {
      fontFamily: SERIF, fontStyle: '600', align: 'center',
    }).setOrigin(0.5).setDepth(5);
    this.discardPileCountText = addText(this, 1_200, 582, '', 18, '#e0d4f1', {
      fontFamily: SERIF, fontStyle: '600', align: 'center',
    }).setOrigin(0.5).setDepth(5);
    this.handCountText = addText(this, 657, 513, '', 13, '#e4d5b7', { fontFamily: SERIF }).setDepth(5);

    const turnButton = this.add.container(1_112, 466).setDepth(9);
    const buttonArt = this.add.graphics();
    buttonArt.fillStyle(0x65472e, 0.98);
    buttonArt.fillRoundedRect(0, 0, 146, 42, 12);
    buttonArt.lineStyle(1.7, 0xf0c777, 0.9);
    buttonArt.strokeRoundedRect(0, 0, 146, 42, 12);
    buttonArt.lineStyle(1, 0xffe6b1, 0.32);
    buttonArt.strokeRoundedRect(4, 4, 138, 34, 9);
    buttonArt.fillStyle(0xf1c875, 0.24);
    buttonArt.fillCircle(24, 21, 10);
    buttonArt.lineStyle(2.2, 0xffdf9e, 0.95);
    buttonArt.lineBetween(18, 21, 30, 21);
    buttonArt.lineBetween(25, 16, 30, 21);
    buttonArt.lineBetween(25, 26, 30, 21);
    const buttonLabel = addText(this, 82, 21, '結束回合', 16, '#fff0d2', {
      fontFamily: SERIF, fontStyle: '600', align: 'center',
    }).setOrigin(0.5).setDepth(10);
    turnButton.add([buttonArt, buttonLabel]);
    const turnHitArea = this.add.zone(1_112, 466, 146, 42).setOrigin(0).setDepth(14).setInteractive({ useHandCursor: true });
    turnHitArea.on('pointerover', () => turnButton.setScale(1.035));
    turnHitArea.on('pointerout', () => turnButton.setScale(1));
    turnHitArea.on('pointerdown', () => this.endPlayerTurn());
    this.endTurnButton = { container: turnButton, hitArea: turnHitArea };

    this.messageText = addText(this, GAME_WIDTH / 2, 479, '', 16, '#efe2cb', {
      fontFamily: SERIF,
      align: 'center',
      backgroundColor: '#11191fbf',
      padding: { left: 16, right: 16, top: 8, bottom: 8 },
    }).setOrigin(0.5);

    this.cardsRoot = this.add.container(0, 0).setDepth(12);

    const floor = this.add.graphics().setDepth(-2);
    floor.fillStyle(0x11161a, 0.56);
    floor.fillEllipse(620, 468, 1_240, 112);
    floor.fillStyle(0xf0b863, 0.05);
    floor.fillEllipse(333, 456, 290, 48);
  }

  private createFireflies() {
    for (let index = 0; index < 15; index += 1) {
      const x = Phaser.Math.Between(90, GAME_WIDTH - 80);
      const y = Phaser.Math.Between(198, 462);
      if (this.reducedMotion && index >= 6) continue;
      const size = Phaser.Math.FloatBetween(1.1, 2.4);
      const firefly = this.add.circle(x, y, size, index % 4 === 0 ? 0xe5bff1 : 0xffd07a, this.reducedMotion ? 0.28 : 0.5)
        .setBlendMode(Phaser.BlendModes.ADD)
        .setData('phase', Phaser.Math.FloatBetween(0, Math.PI * 2))
        .setData('originY', y)
        .setData('drift', Phaser.Math.FloatBetween(2, 10));
      if (!this.reducedMotion) this.tweens.add({ targets: firefly, alpha: { from: 0.15, to: 0.78 }, duration: Phaser.Math.Between(950, 2_400), yoyo: true, repeat: -1 });
    }
  }

  private updateFireflies(delta: number) {
    if (this.reducedMotion) return;
    for (const object of this.children.list) {
      if (!(object instanceof Phaser.GameObjects.Arc) || !object.data?.has('originY')) continue;
      const phase = (object.getData('phase') as number) + delta * 0.00045;
      object.setData('phase', phase);
      object.y = (object.getData('originY') as number) + Math.sin(phase) * (object.getData('drift') as number);
    }
  }

  private updateParallax() {
    if (this.reducedMotion) return;
    const drift = this.parallaxTarget * 2;
    this.backdrop.x = GAME_WIDTH / 2 - this.parallaxTarget * 25;
    this.mist.x = drift * 1.6;
    this.sideCanopy.x = -drift * 0.5;
  }

  private drawHudIcons(state: CombatState) {
    const graphics = this.statusGraphics;
    graphics.clear();

    drawHeartIcon(graphics, 61, 85, 8, 0xe49a87);
    drawShieldIcon(graphics, 246, 85, 8, 0x83c5b4);
    drawStarfireIcon(graphics, 616, 70, 11);
    drawAttackIcon(graphics, 976, 102, 9, state.enemyAttackKind === 'special' ? COLORS.red : COLORS.amber);
    drawDrawPileIcon(graphics, 66, 606, 18, 0xd5c394);
    drawDiscardPileIcon(graphics, 1_174, 606, 18, 0xb9a9d5);
    drawHandCardsIcon(graphics, 637, 514, 9, 0xd5c394);

    const playerRatio = state.playerHealth / state.maxPlayerHealth;
    graphics.fillStyle(0x334145, 1);
    graphics.fillRoundedRect(54, 103, 268, 8, 4);
    graphics.fillStyle(playerRatio < 0.3 ? COLORS.red : 0xb97665, 1);
    graphics.fillRoundedRect(54, 103, Math.max(0, 268 * playerRatio), 8, 4);
    graphics.fillStyle(0xffd7bb, 0.32);
    graphics.fillRoundedRect(56, 104, Math.max(0, 264 * playerRatio), 1.5, 1);

    for (let index = 0; index < state.maxEnergy; index += 1) {
      const x = 577 + index * 14;
      graphics.fillStyle(index < state.energy ? 0xf4b85e : 0x3b4649, index < state.energy ? 1 : 0.9);
      graphics.fillRoundedRect(x - 4.2, 96, 8.4, 7, 3);
      graphics.lineStyle(1, index < state.energy ? 0xffe4a9 : 0x788181, 0.72);
      graphics.strokeRoundedRect(x - 4.2, 96, 8.4, 7, 3);
    }

    const enemyRatio = state.enemyHealth / state.maxEnemyHealth;
    graphics.fillStyle(0x334145, 1);
    graphics.fillRoundedRect(958, 68, 262, 8, 4);
    graphics.fillStyle(state.enemyAttackKind === 'special' ? 0xb67a91 : 0xa36d8c, 1);
    graphics.fillRoundedRect(958, 68, Math.max(0, 262 * enemyRatio), 8, 4);
    graphics.fillStyle(0xf0d6e1, 0.3);
    graphics.fillRoundedRect(960, 69, Math.max(0, 258 * enemyRatio), 1.5, 1);

    for (let index = 0; index < ENCOUNTERS.length; index += 1) {
      const x = 602 + index * 19;
      const active = index === this.run.stageIndex;
      graphics.fillStyle(active ? 0xf0c777 : 0x59615b, active ? 0.95 : 0.72);
      graphics.fillPoints([
        { x, y: 48 }, { x: x + 5, y: 53 }, { x, y: 58 }, { x: x - 5, y: 53 },
      ], true);
    }

    graphics.lineStyle(1, 0xd9c391, 0.24);
    graphics.lineBetween(567, 53, 713, 53);
  }

  private renderCombatState(force = false) {
    const state = this.state;
    this.playerHealthText.setText(`${state.playerHealth} / ${state.maxPlayerHealth}`);
    this.shieldText.setText(String(state.shield));
    this.energyText.setText(`${state.energy} / ${state.maxEnergy}`);
    this.enemyHealthText.setText(`${state.enemyHealth} / ${state.maxEnemyHealth}`);
    this.enemyNameText.setText(state.enemyName);
    this.drawPileCountText.setText(String(state.drawPile.length));
    this.discardPileCountText.setText(String(state.discardPile.length));
    this.enemyDamageText.setText(String(state.enemyAttackDamage));
    this.enemyIntentNameText.setText(state.enemyAttackKind === 'special' ? '蓄力攻擊' : state.enemyAttackName);
    const intentColor = state.enemyAttackKind === 'special' ? '#f0a087' : '#f2d5a9';
    this.enemyDamageText.setColor(intentColor);
    this.enemyIntentNameText.setColor(intentColor);
    this.turnText.setText(state.phase === 'player' ? `第 ${this.run.stageIndex + 1} 夜　・　第 ${state.turnNumber} 回合` : '敵人行動中');
    this.drawHudIcons(state);
    this.handCountText.setText(String(state.hand.length));

    const canEndTurn = state.phase === 'player' && state.result === 'playing' && !this.resolvingCardId;
    this.endTurnButton.container.setAlpha(canEndTurn ? 1 : 0.48);
    if (!canEndTurn && !this.endTurnDisabled) {
      this.endTurnButton.hitArea.disableInteractive();
      this.endTurnDisabled = true;
    } else if (canEndTurn && this.endTurnDisabled) {
      this.endTurnButton.hitArea.setInteractive({ useHandCursor: true });
      this.endTurnDisabled = false;
    }

    if (force || this.renderedMessage !== state.lastMessage) {
      this.messageText.setText(state.lastMessage);
      this.renderedMessage = state.lastMessage;
    }

    const handKey = state.hand.map((card) => card.id).join('|');
    if ((force || handKey !== this.renderedHandKey || state.energy !== this.renderedEnergy) && !this.resolvingCardId) {
      this.drawHand(state.hand, state.energy);
      this.renderedHandKey = handKey;
      this.renderedEnergy = state.energy;
    }
  }

  private drawHand(hand: Card[], energy: number) {
    this.cardsRoot.removeAll(true);
    this.cardViews.clear();
    this.cardFocusRings.clear();
    this.cardZones.forEach((zone) => zone.destroy());
    this.cardZones = [];

    if (hand.length === 0) {
      const emptyHand = this.add.graphics();
      emptyHand.lineStyle(1.4, 0xbfae88, 0.42);
      for (let index = 0; index < 5; index += 1) {
        const offset = index - 2;
        emptyHand.strokeRoundedRect(GAME_WIDTH / 2 - 45 + offset * 13, 557 + Math.abs(offset) * 3, 90, 118, 10);
      }
      drawDrawPileIcon(emptyHand, GAME_WIDTH / 2, 611, 18, 0xd5c394);
      this.cardsRoot.add(emptyHand);
      return;
    }

    const cardHeight = CARD_HEIGHT;
    const gap = hand.length > 6 ? 8 : CARD_GAP;
    const sideReserve = hand.length > 6 ? 144 : 36;
    const width = Math.min(CARD_WIDTH, (GAME_WIDTH - sideReserve * 2 - (hand.length - 1) * gap) / hand.length);
    const totalWidth = hand.length * width + (hand.length - 1) * gap;
    const startX = (GAME_WIDTH - totalWidth) / 2;
    const y = 601;

    hand.forEach((card, index) => {
      const x = startX + index * (width + gap);
      const container = this.add.container(x + width / 2, y);
      const playable = this.state.phase === 'player' && energy >= card.cost;
      const accent = this.getCardAccent(card);
      const graphics = this.add.graphics();
      graphics.fillStyle(playable ? 0x202c2f : 0x1a2327, 0.98);
      graphics.fillRoundedRect(-width / 2, -cardHeight / 2, width, cardHeight, 12);
      graphics.lineStyle(1.5, accent, playable ? 0.78 : 0.38);
      graphics.strokeRoundedRect(-width / 2, -cardHeight / 2, width, cardHeight, 12);
      graphics.fillStyle(accent, playable ? 0.16 : 0.08);
      graphics.fillRoundedRect(-width / 2 + 1, -cardHeight / 2 + 1, width - 2, 36, { tl: 11, tr: 11, bl: 0, br: 0 });

      const cost = this.add.circle(-width / 2 + 20, -cardHeight / 2 + 19, 14, 0x564330, 1)
        .setStrokeStyle(1, COLORS.amber, 0.8);
      const costLabel = addText(this, -width / 2 + 20, -cardHeight / 2 + 19, `${card.cost}`, 16, '#ffdda0', {
        fontFamily: SERIF,
        align: 'center',
      }).setOrigin(0.5);
      const hotkey = this.add.circle(width / 2 - 17, -cardHeight / 2 + 19, 11, playable ? 0x6a512f : 0x30383a, 0.95)
        .setStrokeStyle(1, playable ? COLORS.amber : 0x7a807b, 0.8);
      const hotkeyLabel = addText(this, width / 2 - 17, -cardHeight / 2 + 19, String(index + 1), 12, playable ? '#ffdda0' : '#b0aa9e', {
        fontFamily: SERIF, align: 'center',
      }).setOrigin(0.5);
      const title = addText(this, 4, -cardHeight / 2 + 20, card.name, width < 132 ? 13 : 15, playable ? '#f3e8d3' : '#a59d8f', {
        fontFamily: SERIF,
        fontStyle: '600',
        align: 'center',
      }).setOrigin(0.5);
      const seal = this.add.graphics();
      this.drawCardSeal(seal, card.kind, accent);
      const description = addText(this, 0, cardHeight / 2 - 33, card.description, width < 132 ? 12 : 13, playable ? '#e5d7bb' : '#aaa294', {
        fontFamily: SERIF,
        align: 'center',
        wordWrap: { width: width - 14 },
      }).setOrigin(0.5);
      const focusRing = this.add.graphics();
      focusRing.lineStyle(2, accent, 0.96);
      focusRing.strokeRoundedRect(-width / 2 - 2, -cardHeight / 2 - 2, width + 4, cardHeight + 4, 13);
      focusRing.setVisible(false);
      container.add([graphics, cost, costLabel, hotkey, hotkeyLabel, title, seal, description, focusRing]);
      container.setAlpha(playable ? 1 : 0.76);
      this.cardsRoot.add(container);
      this.cardViews.set(card.id, container);
      this.cardFocusRings.set(card.id, focusRing);

      const zone = this.add.zone(x, y - cardHeight / 2, width, cardHeight)
        .setOrigin(0)
        .setDepth(13)
        .setInteractive({ useHandCursor: true });
      zone.on('pointerover', () => {
        this.cardsRoot.bringToTop(container);
        focusRing.setVisible(true);
        if (!this.reducedMotion) {
          this.tweens.add({ targets: container, y: y - 12, scaleX: 1.035, scaleY: 1.035, duration: 100, ease: 'Sine.easeOut' });
        }
      });
      zone.on('pointerout', () => {
        if (this.dragState?.container === container && this.dragState.dragging) return;
        focusRing.setVisible(false);
        if (!this.reducedMotion && this.dragState?.container !== container) {
          this.tweens.add({ targets: container, y, scaleX: 1, scaleY: 1, duration: 110, ease: 'Sine.easeIn' });
        }
      });
      zone.on('pointerdown', (pointer: Phaser.Input.Pointer) => {
        if (this.resolvingCardId) return;
        this.dragState = {
          card,
          container,
          startX: pointer.x,
          startY: pointer.y,
          originX: container.x,
          originY: container.y,
          dragging: false,
        };
        this.cardsRoot.bringToTop(container);
        focusRing.setVisible(true);
      });
      this.cardZones.push(zone);
    });
  }

  private updateCardDrag(pointer: Phaser.Input.Pointer) {
    const drag = this.dragState;
    if (!drag || !pointer.isDown || this.resolvingCardId) return;

    if (!drag.dragging && Phaser.Math.Distance.Between(pointer.x, pointer.y, drag.startX, drag.startY) > 11) {
      drag.dragging = true;
      this.cardsRoot.bringToTop(drag.container);
      this.showCardTargets(drag.card);
    }
    if (drag.dragging) drag.container.setPosition(pointer.x, pointer.y);
  }

  private showCardTargets(card: Card) {
    this.targetGraphics.clear();
    if (this.state.phase !== 'player' || card.cost > this.state.energy) {
      this.targetGraphics.setVisible(false);
      return;
    }

    const needsEnemy = card.effects.some((effect) => effect.type === 'damage');
    const needsPlayer = card.effects.some((effect) => effect.type === 'shield' || effect.type === 'heal');
    const color = needsEnemy ? COLORS.amber : COLORS.teal;
    this.targetGraphics.lineStyle(3, color, 0.88);
    this.targetGraphics.fillStyle(color, 0.08);
    if (needsEnemy) {
      this.targetGraphics.fillRoundedRect(808, 240, 244, 290, 24);
      this.targetGraphics.strokeRoundedRect(808, 240, 244, 290, 24);
    }
    if (needsPlayer) {
      this.targetGraphics.fillRoundedRect(224, 248, 230, 288, 24);
      this.targetGraphics.strokeRoundedRect(224, 248, 230, 288, 24);
    }
    if (!needsEnemy && !needsPlayer) {
      this.targetGraphics.fillRoundedRect(455, 244, 370, 266, 24);
      this.targetGraphics.strokeRoundedRect(455, 244, 370, 266, 24);
    }
    this.targetGraphics.setVisible(true);
  }

  private canDropCardOnTarget(card: Card, pointer: Phaser.Input.Pointer) {
    if (this.state.phase !== 'player' || card.cost > this.state.energy) return false;
    const needsEnemy = card.effects.some((effect) => effect.type === 'damage');
    const needsPlayer = card.effects.some((effect) => effect.type === 'shield' || effect.type === 'heal');
    const enemyTarget = pointer.x >= 808 && pointer.x <= 1_052 && pointer.y >= 240 && pointer.y <= 530;
    const playerTarget = pointer.x >= 224 && pointer.x <= 454 && pointer.y >= 248 && pointer.y <= 536;
    const openTarget = pointer.x >= 455 && pointer.x <= 825 && pointer.y >= 244 && pointer.y <= 510;
    if (needsEnemy && needsPlayer) return enemyTarget || playerTarget;
    if (needsEnemy) return enemyTarget;
    if (needsPlayer) return playerTarget;
    return openTarget;
  }

  private finishCardPointer(pointer: Phaser.Input.Pointer) {
    const drag = this.dragState;
    if (!drag) return;
    this.dragState = null;
    this.targetGraphics.clear().setVisible(false);

    if (drag.dragging && !this.canDropCardOnTarget(drag.card, pointer)) {
      drag.container.setPosition(drag.originX, drag.originY).setScale(1);
      this.cardFocusRings.get(drag.card.id)?.setVisible(false);
      this.state = {
        ...this.state,
        lastMessage: drag.card.cost > this.state.energy ? '星火不足；這張牌暫時無法使用。' : '目標不合，卡牌沒有使用。',
      };
      this.renderCombatState(true);
      return;
    }

    this.playCardById(drag.card.id, drag.container);
  }

  private playCardById(cardId: string, cardView = this.cardViews.get(cardId)) {
    if (this.state.result !== 'playing' || this.state.phase !== 'player' || this.resolvingCardId) return;
    const card = this.state.hand.find((handCard) => handCard.id === cardId);
    if (!card) return;

    const previousState = this.state;
    const nextState = playCard(previousState, cardId);
    const wasPlayed = !nextState.hand.some((handCard) => handCard.id === cardId);
    this.state = nextState;
    if (!wasPlayed) {
      this.renderCombatState(true);
      return;
    }

    this.resolvingCardId = cardId;
    const damage = previousState.enemyHealth - nextState.enemyHealth;
    const healing = nextState.playerHealth - previousState.playerHealth;
    const shieldGain = nextState.shield - previousState.shield;
    if (damage > 0) {
      this.showCombatNumber(930, 294, `−${damage}`, '#f2b967');
      this.playArcaneBolt(385, 360, 930, 330, 0xffc66e);
      this.tweens.add({ targets: this.enemyArt, scaleX: 1.08, scaleY: 0.94, yoyo: true, duration: 100, repeat: 1 });
    }
    if (healing > 0) {
      this.showCombatNumber(338, 300, `+${healing}`, '#a6dbad');
      this.playMagicBurst(338, 364, 0xffcf79, 'heal');
    }
    if (shieldGain > 0) {
      this.showCombatNumber(338, 330, `+${shieldGain}`, '#9dd9c7');
      this.playMagicBurst(338, 382, 0x7ed7c1, 'ward');
    }
    if (card.effects.some((effect) => effect.type === 'draw')) {
      this.playMagicBurst(640, 385, 0xb9a7fa, 'rune');
    }
    const targetX = card.effects.some((effect) => effect.type === 'damage')
      ? 930
      : card.effects.some((effect) => effect.type === 'shield' || effect.type === 'heal') ? 338 : GAME_WIDTH / 2;
    const targetY = card.effects.some((effect) => effect.type === 'damage') ? 365 : 388;
    const finishResolution = () => {
      if (this.resolvingCardId !== cardId) return;
      this.resolvingCardId = null;
      this.renderCombatState(true);
      if (this.state.result !== 'playing') this.showResult();
    };

    if (cardView) {
      this.tweens.killTweensOf(cardView);
      this.tweens.add({
        targets: cardView,
        x: targetX,
        y: targetY,
        scaleX: 0.34,
        scaleY: 0.34,
        alpha: 0.25,
        duration: this.reducedMotion ? 1 : 270,
        ease: 'Cubic.easeIn',
        onComplete: finishResolution,
      });
    } else {
      finishResolution();
    }
    this.renderCombatState(true);
  }

  private endPlayerTurn() {
    if (this.state.result !== 'playing' || this.state.phase !== 'player' || this.resolvingCardId) return;
    this.state = beginEnemyTurn(this.state);
    this.renderCombatState(true);

    const resolveTurn = () => {
      const previousHealth = this.state.playerHealth;
      const previousShield = this.state.shield;
      const previousAttack = this.state.enemyAttackDamage;
      this.state = resolveEnemyTurn(this.state);
      const healthLost = previousHealth - this.state.playerHealth;
      const shieldUsed = Math.min(previousShield, previousAttack);
      if (healthLost > 0 || shieldUsed > 0) this.playMagicBurst(374, 362, 0xd47b9b, 'impact');
      if (shieldUsed > 0) this.showCombatNumber(338, 326, `護盾 ${shieldUsed}`, '#9dd9c7');
      if (healthLost > 0) this.showCombatNumber(338, 292, `−${healthLost}`, '#f08a78');
      this.renderCombatState(true);
      if (this.state.result !== 'playing') this.showResult();
    };

    if (this.reducedMotion) {
      resolveTurn();
      return;
    }
    this.tweens.add({
      targets: this.enemyArt,
      x: 858,
      duration: 180,
      yoyo: true,
      repeat: 1,
      ease: 'Cubic.easeIn',
      onComplete: resolveTurn,
    });
  }

  private playArcaneBolt(startX: number, startY: number, targetX: number, targetY: number, color: number) {
    if (this.reducedMotion) return;
    const bolt = this.add.container(startX, startY).setDepth(19);
    const halo = this.add.circle(0, 0, 18, color, 0.22).setBlendMode(Phaser.BlendModes.ADD);
    const core = this.add.circle(0, 0, 6, 0xfff0c5, 1).setBlendMode(Phaser.BlendModes.ADD);
    const rune = this.add.graphics();
    rune.lineStyle(2, color, 0.94);
    rune.strokeCircle(0, 0, 11);
    rune.lineBetween(-15, 0, -8, 0);
    rune.lineBetween(8, 0, 15, 0);
    rune.lineBetween(0, -15, 0, -8);
    rune.lineBetween(0, 8, 0, 15);
    bolt.add([halo, rune, core]);
    this.tweens.add({
      targets: bolt,
      x: targetX,
      y: targetY,
      angle: 270,
      scaleX: 0.72,
      scaleY: 0.72,
      duration: 360,
      ease: 'Cubic.easeIn',
      onComplete: () => {
        bolt.destroy();
        this.playMagicBurst(targetX, targetY, color, 'rune');
      },
    });
  }

  private playMagicBurst(x: number, y: number, color: number, form: 'rune' | 'ward' | 'heal' | 'impact') {
    if (this.reducedMotion) return;
    const glyph = this.add.graphics().setPosition(x, y).setDepth(18).setBlendMode(Phaser.BlendModes.ADD);
    glyph.lineStyle(form === 'impact' ? 3 : 2, color, 0.94);
    glyph.strokeCircle(0, 0, form === 'ward' ? 25 : 19);
    glyph.strokeCircle(0, 0, form === 'ward' ? 31 : 26);

    if (form === 'ward') {
      glyph.strokePoints([
        { x: 0, y: -29 }, { x: 24, y: -17 }, { x: 20, y: 11 },
        { x: 0, y: 29 }, { x: -20, y: 11 }, { x: -24, y: -17 },
      ], true);
      glyph.lineBetween(-10, 0, -2, 8);
      glyph.lineBetween(-2, 8, 13, -10);
    } else if (form === 'heal') {
      glyph.lineBetween(-10, 0, 10, 0);
      glyph.lineBetween(0, -10, 0, 10);
      glyph.strokeCircle(0, 0, 10);
    } else if (form === 'impact') {
      glyph.beginPath();
      glyph.moveTo(-28, -20);
      glyph.lineTo(-10, -4);
      glyph.lineTo(-24, 10);
      glyph.moveTo(28, -17);
      glyph.lineTo(12, -2);
      glyph.lineTo(25, 13);
      glyph.strokePath();
    } else {
      for (let index = 0; index < 6; index += 1) {
        const angle = (Math.PI * 2 * index) / 6;
        glyph.lineBetween(Math.cos(angle) * 13, Math.sin(angle) * 13, Math.cos(angle) * 30, Math.sin(angle) * 30);
      }
      glyph.fillStyle(color, 0.9);
      glyph.fillPoints([{ x: 0, y: -5 }, { x: 5, y: 0 }, { x: 0, y: 5 }, { x: -5, y: 0 }], true);
    }

    const bloom = this.add.circle(x, y, form === 'ward' ? 24 : 17, color, 0.18)
      .setBlendMode(Phaser.BlendModes.ADD)
      .setDepth(17);
    this.tweens.add({
      targets: glyph,
      scaleX: 1.7,
      scaleY: 1.7,
      angle: form === 'impact' ? -18 : 52,
      alpha: 0,
      duration: 480,
      ease: 'Cubic.easeOut',
      onComplete: () => glyph.destroy(),
    });
    this.tweens.add({
      targets: bloom,
      scale: 2.4,
      alpha: 0,
      duration: 360,
      ease: 'Sine.easeOut',
      onComplete: () => bloom.destroy(),
    });

    if (form === 'impact' || form === 'rune') {
      for (let index = 0; index < 8; index += 1) {
        const angle = (Math.PI * 2 * index) / 8;
        const distance = form === 'impact' ? 42 : 34;
        const mote = this.add.circle(x, y, index % 3 === 0 ? 3 : 2, color, 0.95)
          .setBlendMode(Phaser.BlendModes.ADD)
          .setDepth(19);
        this.tweens.add({
          targets: mote,
          x: x + Math.cos(angle) * distance,
          y: y + Math.sin(angle) * distance,
          scale: 0.15,
          alpha: 0,
          duration: 430,
          ease: 'Cubic.easeOut',
          onComplete: () => mote.destroy(),
        });
      }
    }
  }

  private showCombatNumber(x: number, y: number, value: string, color: string) {
    const number = addText(this, x, y, value, 24, color, {
      fontFamily: SERIF,
      fontStyle: '600',
      stroke: '#101519',
      strokeThickness: 4,
    }).setOrigin(0.5).setDepth(18);
    this.tweens.add({
      targets: number,
      y: y - 36,
      alpha: 0,
      duration: this.reducedMotion ? 1 : 560,
      ease: 'Sine.easeOut',
      onComplete: () => number.destroy(),
    });
  }

  private drawCardSeal(graphics: Phaser.GameObjects.Graphics, kind: Card['kind'], accent: number) {
    graphics.fillStyle(accent, 0.11);
    graphics.fillCircle(0, 4, 32);
    graphics.lineStyle(2, accent, 0.9);
    if (kind === 'attack') {
      graphics.fillStyle(accent, 0.95);
      graphics.fillPoints([{ x: -2, y: -25 }, { x: 15, y: -1 }, { x: 6, y: -1 }, { x: 10, y: 19 }, { x: -13, y: -4 }, { x: -4, y: -4 }], true);
      graphics.fillStyle(0xffe3a4, 0.95);
      graphics.fillTriangle(0, -14, 4, -2, -3, -3);
    } else if (kind === 'defense') {
      graphics.strokePoints([
        { x: 0, y: -23 }, { x: 19, y: -15 }, { x: 15, y: 5 },
        { x: 0, y: 24 }, { x: -15, y: 5 }, { x: -19, y: -15 },
      ], true);
      graphics.lineStyle(2, accent, 0.72);
      graphics.lineBetween(-8, 0, -1, 8);
      graphics.lineBetween(-1, 8, 10, -7);
    } else if (kind === 'draw') {
      graphics.lineStyle(3, accent, 0.9);
      graphics.lineBetween(0, -23, 0, 23);
      graphics.lineBetween(-23, 0, 23, 0);
      graphics.lineBetween(-16, -16, 16, 16);
      graphics.lineBetween(16, -16, -16, 16);
      graphics.fillStyle(0xd8c7ff, 0.9);
      graphics.fillCircle(0, 0, 5);
    } else {
      graphics.strokeCircle(0, 2, 17);
      graphics.lineStyle(4, accent, 0.95);
      graphics.lineBetween(-8, 2, 8, 2);
      graphics.lineBetween(0, -6, 0, 10);
      graphics.fillStyle(0xf0a49a, 0.95);
      graphics.fillPoints([{ x: -23, y: -21 }, { x: -8, y: -15 }, { x: -18, y: -7 }], true);
    }
  }

  private getCardAccent(card: Card) {
    if (card.kind === 'attack') return card.cost >= 4 ? 0xf5c76f : 0xe7a55b;
    if (card.kind === 'defense') return 0x7cc4ae;
    if (card.kind === 'draw') return 0xb4a0e3;
    return 0xe18478;
  }


  private showResult() {
    if (this.resultShown) return;
    this.resultShown = true;
    this.tweens.killTweensOf(this.enemyArt);
    this.enemyArt.setAlpha(this.state.result === 'victory' ? 0.28 : 1);
    this.recordOutcome();
    this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, 0x0b0d12, 0.66).setDepth(20);
    drawPanel(this, 408, 226, 464, 268, 0x172329, 0.98, 22).setDepth(21);

    const won = this.state.result === 'victory';
    addText(this, GAME_WIDTH / 2, 278, won ? '霧散之後' : '燈火暫歇', 37, won ? '#f4d493' : '#e5b2a5', {
      fontFamily: SERIF,
      align: 'center',
      fontStyle: '600',
    }).setOrigin(0.5).setDepth(22);
    const isFinalBattle = this.run.stageIndex === ENCOUNTERS.length - 1;
    addText(this, GAME_WIDTH / 2, 339, won
      ? `${this.encounter.name}倒下了。獲得 ${this.victoryReward} 枚夜行幣。`
      : '這一夜的旅程到此為止；已取得的夜行幣仍會保留。', 17, '#d8cbb5', {
      fontFamily: SERIF,
      align: 'center',
    }).setOrigin(0.5).setDepth(22);
    addText(this, GAME_WIDTH / 2, 381, `旅人生命　${this.state.playerHealth} / ${this.state.maxPlayerHealth}`, 15, '#bcb19c', {
      fontFamily: SERIF,
      align: 'center',
    }).setOrigin(0.5).setDepth(22);

    const buttonLabel = won
      ? isFinalBattle ? '查看旅程' : '領取旅途選擇'
      : '整理旅程';
    const button = addButton(this, 524, 421, 232, 52, buttonLabel, () => {
      if (won && !isFinalBattle) this.scene.start('RewardScene');
      else this.scene.start('RunSummaryScene');
    }, true);
    button.container.setDepth(22);
    button.hitArea.setDepth(23);
  }

  private recordOutcome() {
    if (this.outcomeRecorded) return;
    this.outcomeRecorded = true;
    const profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined);
    if (this.state.result === 'victory') {
      const receipt = recordEncounterVictory(this.run, profile ?? {
        version: 1, currency: 0, completedRuns: 0, bossWins: 0, claimedRewardIds: [],
      }, this.state.playerHealth);
      this.run = receipt.run;
      this.victoryReward = receipt.reward;
      this.registry.set('adventureRun', receipt.run);
      this.registry.set('adventureProfile', receipt.profile);
      saveAdventureProfile(receipt.profile);
    } else {
      this.run = recordAdventureDefeat(this.run);
      this.registry.set('adventureRun', this.run);
    }
  }

}
