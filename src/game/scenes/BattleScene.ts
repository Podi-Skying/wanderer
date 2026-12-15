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
  createCombatState,
  playCard,
  tickCombat,
  type Card,
  type CombatState,
} from '../systems/combat';
import { addButton, addText, COLORS, drawGoblin, drawPanel, drawTraveler, SERIF } from '../ui/draw';

const CARD_WIDTH = 138;
const CARD_HEIGHT = 166;
const CARD_GAP = 12;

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
  private statusGraphics!: Phaser.GameObjects.Graphics;
  private playerHealthText!: Phaser.GameObjects.Text;
  private shieldText!: Phaser.GameObjects.Text;
  private energyText!: Phaser.GameObjects.Text;
  private enemyHealthText!: Phaser.GameObjects.Text;
  private enemyNameText!: Phaser.GameObjects.Text;
  private intentText!: Phaser.GameObjects.Text;
  private pilesText!: Phaser.GameObjects.Text;
  private messageText!: Phaser.GameObjects.Text;
  private parallaxTarget = 0;
  private renderElapsed = 0;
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
    });
    this.input.keyboard?.on('keydown', (event: KeyboardEvent) => {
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
    });
  }

  update(_time: number, delta: number) {
    if (this.state.result !== 'playing') return;
    this.state = tickCombat(this.state, delta);
    this.renderElapsed += delta;
    if (this.renderElapsed >= 90) {
      this.renderElapsed %= 90;
      this.renderCombatState();
    }
    this.updateParallax();
    this.updateFireflies(delta);
    if (this.state.result !== 'playing') this.showResult();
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
    const traveler = drawTraveler(this, 338, 404);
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
      this.tweens.add({ targets: traveler.body, y: 399, duration: 1_700, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }
    this.enemyArt = drawGoblin(this, 930, 397, this.encounter.spriteTexture);
    if (!this.reducedMotion) this.tweens.add({ targets: this.enemyArt, y: 402, duration: 1_300, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
  }

  private createHud() {
    drawPanel(this, 34, 22, 1_212, 127, 0x11191f, 0.9, 17);

    addText(this, 60, 38, `第 ${this.run.stageIndex + 1} 戰　・　霧林之門`, 15, '#d9b876', { fontFamily: SERIF, letterSpacing: 2 });
    addText(this, 60, 66, '提燈旅人', 25, '#f2e6cf', { fontFamily: SERIF, fontStyle: '600' });
    addText(this, 60, 108, '旅人', 14, '#cfc5b2', { fontFamily: SERIF });
    this.playerHealthText = addText(this, 236, 108, '', 14, '#f1e7d0', { fontFamily: SERIF, align: 'right' }).setOrigin(1, 0);
    this.shieldText = addText(this, 60, 127, '', 12, '#84c2b2', { fontFamily: SERIF });

    this.statusGraphics = this.add.graphics();
    addText(this, 445, 42, '星火', 13, '#d7c3a1', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    this.energyText = addText(this, 445, 60, '', 25, '#ffe0a0', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    addText(this, 445, 128, '每秒回復 1', 11, '#c5b9a2', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);

    this.pilesText = addText(this, 590, 69, '', 15, '#d8ccb5', { fontFamily: SERIF, lineSpacing: 8 });
    this.enemyNameText = addText(this, 924, 65, this.encounter.name, 21, '#f2e6cf', { fontFamily: SERIF, fontStyle: '600' });
    this.enemyHealthText = addText(this, 1_214, 108, '', 14, '#f1e7d0', { fontFamily: SERIF, align: 'right' }).setOrigin(1, 0);
    this.intentText = addText(this, 1_000, 161, '', 14, '#f2d5a9', { fontFamily: SERIF });
    this.messageText = addText(this, GAME_WIDTH / 2, 479, '', 16, '#efe2cb', {
      fontFamily: SERIF,
      align: 'center',
      backgroundColor: '#11191fbf',
      padding: { left: 16, right: 16, top: 8, bottom: 8 },
    }).setOrigin(0.5);

    addText(this, 64, 511, '手札', 14, '#ddc99d', { fontFamily: SERIF });
    addText(this, 1_215, 511, '按 1–8 或點擊出牌　・　戰鬥持續進行', 13, '#c5b9a2', {
      fontFamily: SERIF,
      align: 'right',
    }).setOrigin(1, 0);
    this.cardsRoot = this.add.container(0, 0);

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

  private renderCombatState(force = false) {
    const state = this.state;
    this.playerHealthText.setText(`${state.playerHealth} / ${state.maxPlayerHealth}`);
    this.shieldText.setText(`護盾 ${state.shield}`);
    this.energyText.setText(`${state.energy} / ${state.maxEnergy}`);
    this.enemyHealthText.setText(String(state.enemyHealth) + ' / ' + String(state.maxEnemyHealth));
    this.enemyNameText.setText(state.enemyName);
    this.pilesText.setText('抽牌堆  ' + state.drawPile.length + ' 張\n棄牌堆  ' + state.discardPile.length + ' 張');

    this.statusGraphics.clear();
    this.statusGraphics.lineStyle(1, 0x9c8967, 0.42);
    this.statusGraphics.lineBetween(330, 41, 330, 133);
    this.statusGraphics.lineBetween(559, 41, 559, 133);
    this.statusGraphics.lineBetween(861, 41, 861, 133);
    for (let index = 0; index < state.maxEnergy; index += 1) {
      const x = 394 + index * 11.3;
      this.statusGraphics.fillStyle(index < state.energy ? 0xf4b85e : 0x445054, index < state.energy ? 1 : 0.85);
      this.statusGraphics.fillCircle(x, 114, 4.2);
      this.statusGraphics.lineStyle(1, index < state.energy ? 0xffe4a9 : 0x788181, 0.72);
      this.statusGraphics.strokeCircle(x, 114, 4.2);
    }
    const playerRatio = state.playerHealth / state.maxPlayerHealth;
    this.statusGraphics.fillStyle(0x334145, 1);
    this.statusGraphics.fillRoundedRect(60, 91, 238, 8, 4);
    this.statusGraphics.fillStyle(playerRatio < 0.3 ? COLORS.red : 0xb97665, 1);
    this.statusGraphics.fillRoundedRect(60, 91, Math.max(0, 238 * playerRatio), 8, 4);
    this.statusGraphics.fillStyle(0x334145, 1);
    this.statusGraphics.fillRoundedRect(924, 91, 275, 8, 4);
    this.statusGraphics.fillStyle(0xa36d8c, 1);
    this.statusGraphics.fillRoundedRect(924, 91, Math.max(0, 275 * state.enemyHealth / state.maxEnemyHealth), 8, 4);

    const intentRatio = Phaser.Math.Clamp(state.enemyAttackCountdownMs / state.enemyAttackIntervalMs, 0, 1);
    this.statusGraphics.fillStyle(0x182127, 0.94);
    this.statusGraphics.fillRoundedRect(892, 156, 354, 49, 13);
    this.statusGraphics.lineStyle(1, 0xd1a46a, 0.38);
    this.statusGraphics.strokeRoundedRect(892, 156, 354, 49, 13);
    this.statusGraphics.fillStyle(0x3a3030, 1);
    this.statusGraphics.fillRoundedRect(909, 184, 318, 5, 3);
    this.statusGraphics.fillStyle(state.enemyAttackCountdownMs <= 1_500 ? COLORS.red : COLORS.amber, 0.9);
    this.statusGraphics.fillRoundedRect(909, 184, 318 * intentRatio, 5, 3);
    const countdown = (state.enemyAttackCountdownMs / 1_000).toFixed(1);
    const chargedAttack = state.enemyAttackKind === 'special';
    const telegraph = chargedAttack ? '根脈爆發蓄力' : state.enemyAttackName;
    this.intentText.setText(telegraph + '  ' + state.enemyAttackDamage + ' 傷害  ' + countdown + ' 秒後');
    this.intentText.setColor(state.enemyAttackCountdownMs <= 1_500 || chargedAttack ? '#f0a087' : '#f2d5a9');

    if (force || this.renderedMessage !== state.lastMessage) {
      this.messageText.setText(state.lastMessage);
      this.renderedMessage = state.lastMessage;
    }

    const handKey = state.hand.map((card) => card.id).join('|');
    if (force || handKey !== this.renderedHandKey || state.energy !== this.renderedEnergy) {
      this.drawHand(state.hand, state.energy);
      this.renderedHandKey = handKey;
      this.renderedEnergy = state.energy;
    }
  }

  private drawHand(hand: Card[], energy: number) {
    this.cardsRoot.removeAll(true);
    this.cardZones.forEach((zone) => zone.destroy());
    this.cardZones = [];

    if (hand.length === 0) {
      addText(this, GAME_WIDTH / 2, 594, '手牌已用盡　・　新牌會隨時間進入手中', 18, '#cfc2aa', {
        fontFamily: SERIF,
        align: 'center',
      }).setOrigin(0.5).setData('handEmpty', true);
      const emptyText = this.children.list.filter((child) => child instanceof Phaser.GameObjects.Text && child.getData('handEmpty'));
      for (const item of emptyText) this.cardsRoot.add(item);
      return;
    }

    const width = Math.min(CARD_WIDTH, (GAME_WIDTH - 72 - (hand.length - 1) * CARD_GAP) / hand.length);
    const cardHeight = CARD_HEIGHT;
    const gap = hand.length > 6 ? 8 : CARD_GAP;
    const totalWidth = hand.length * width + (hand.length - 1) * gap;
    const startX = (GAME_WIDTH - totalWidth) / 2;
    const y = 601;

    hand.forEach((card, index) => {
      const x = startX + index * (width + gap);
      const container = this.add.container(x + width / 2, y);
      const playable = energy >= card.cost;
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
      const typeLabel = addText(this, 0, cardHeight / 2 - 11, this.getCardKindLabel(card.kind), 11, Phaser.Display.Color.IntegerToColor(accent).rgba, {
        fontFamily: SERIF,
        align: 'center',
      }).setOrigin(0.5);

      container.add([graphics, cost, costLabel, hotkey, hotkeyLabel, title, seal, description, typeLabel]);
      container.setAlpha(playable ? 1 : 0.76);
      this.cardsRoot.add(container);

      const zone = this.add.zone(x, y - cardHeight / 2, width, cardHeight)
        .setOrigin(0)
        .setInteractive({ useHandCursor: true });
      zone.on('pointerover', () => { if (!this.reducedMotion) this.tweens.add({ targets: container, y: y - 11, duration: 90, ease: 'Sine.easeOut' }); });
      zone.on('pointerout', () => { if (!this.reducedMotion) this.tweens.add({ targets: container, y, duration: 100, ease: 'Sine.easeIn' }); });
      zone.on('pointerdown', () => this.playCardById(card.id));
      this.cardZones.push(zone);
    });
  }

  private playCardById(cardId: string) {
    if (this.state.result !== 'playing') return;
    this.state = playCard(this.state, cardId);
    this.renderCombatState(true);
    if (this.state.result !== 'playing') this.showResult();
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

  private getCardKindLabel(kind: Card['kind']) {
    if (kind === 'attack') return '咒火';
    if (kind === 'defense') return '護身';
    if (kind === 'draw') return '記憶';
    return '治癒';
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
