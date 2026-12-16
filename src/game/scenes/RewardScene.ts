import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { ENCOUNTERS, ENCOUNTER_STAR_SAND_REWARDS } from '../data/enemies';
import {
  ADVENTURE_CARD_REWARDS,
  addRewardCard,
  advanceAdventure,
  healAdventureRun,
  upgradeDeckCard,
  type AdventureRun,
} from '../systems/adventure';
import { addButton, addText, COLORS, drawPanel, SERIF } from '../ui/draw';

export class RewardScene extends Phaser.Scene {
  private run!: AdventureRun;
  private choiceElements: Phaser.GameObjects.GameObject[] = [];
  private choiceButtons: ReturnType<typeof addButton>[] = [];
  private selectedChoiceIndex = 0;

  constructor() {
    super('RewardScene');
  }

  create() {
    this.run = this.registry.get('adventureRun') as AdventureRun;
    this.input.keyboard?.on('keydown', this.handleChoiceKeydown, this);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      this.input.keyboard?.off('keydown', this.handleChoiceKeydown, this);
    });
    const stage = this.run.stageIndex;
    const backdrop = this.textures.exists('forest-passage')
      ? this.add.image(GAME_WIDTH / 2, GAME_HEIGHT / 2, 'forest-passage').setDisplaySize(1_440, 810)
      : this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, COLORS.ink);
    backdrop.setDepth(-3);
    if (backdrop instanceof Phaser.GameObjects.Image) backdrop.setTint(0x8990a1);
    this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, 0x0c1118, 0.58).setDepth(-2);
    drawPanel(this, 55, 45, 1_170, 625, 0x11191f, 0.94, 20);

    addText(this, GAME_WIDTH / 2, 78, `第 ${stage + 1} 戰後　・　${ENCOUNTERS[stage].name}`, 17, '#d2b77d', {
      fontFamily: SERIF, align: 'center', letterSpacing: 2,
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 112, '星沙已收入旅人的行囊', 31, '#f4e6c9', {
      fontFamily: SERIF, fontStyle: '600', align: 'center',
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 153, `本戰獲得 ${ENCOUNTER_STAR_SAND_REWARDS[stage]} 星沙　・　旅程累計 ${this.run.earnedStarSand} 星沙`, 15, '#d2b77d', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 194, `旅人生命　${this.run.playerHealth} / ${this.run.maxPlayerHealth}`, 15, '#cfc5b2', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5);

    if (stage === 0) {
      addText(this, GAME_WIDTH / 2, 343, '林間的火光指向更深處。收好牌組，繼續前行。', 20, '#e7d9bc', {
        fontFamily: SERIF, align: 'center',
      }).setOrigin(0.5);
      this.showContinueButton();
    } else if (stage === 1) {
      addText(this, GAME_WIDTH / 2, 343, '篇章「石門之息」已收入旅人的行囊。', 20, '#e7d9bc', {
        fontFamily: SERIF, align: 'center',
      }).setOrigin(0.5);
      this.showContinueButton();
    } else if (stage === 2) {
      addText(this, GAME_WIDTH / 2, 238, '選擇一張新卡加入本次旅程的牌組', 17, '#e7d9bc', {
        fontFamily: SERIF, align: 'center',
      }).setOrigin(0.5);
      this.showNewCardChoices();
    } else if (stage === 3) {
      addText(this, GAME_WIDTH / 2, 238, '選擇一張牌強化；這項成長只保留在本次旅程', 17, '#e7d9bc', {
        fontFamily: SERIF, align: 'center',
      }).setOrigin(0.5);
      this.showUpgradeChoices();
    } else if (stage === 4) {
      addText(this, GAME_WIDTH / 2, 250, '旅人可以選擇一份補給', 18, '#e7d9bc', {
        fontFamily: SERIF, align: 'center',
      }).setOrigin(0.5);
      this.showFinalRewardChoices();
    }
  }

  private showNewCardChoices(withBackButton = false) {
    this.clearChoices();
    ADVENTURE_CARD_REWARDS.forEach((card, index) => {
      const button = addButton(this, 264, 285 + index * 79, 752, 62, `${index + 1}. ${card.name}　・　${card.description}`, () => {
        this.run = addRewardCard(this.run, card);
        this.finishChoice(`「${card.name}」加入了牌組。`);
      });
      this.addChoice(button);
    });
    if (withBackButton) {
      const back = addButton(this, 76, 592, 150, 42, '返回補給選擇', () => this.showFinalRewardChoices());
      this.addChoice(back);
    }
  }

  private showUpgradeChoices(withBackButton = false) {
    this.clearChoices();
    const width = 218;
    this.run.deck.forEach((card, index) => {
      const column = index % 5;
      const row = Math.floor(index / 5);
      const effectSummary = card.effects.map((effect) => {
        if (effect.type === 'damage') return `${effect.amount} 傷害`;
        if (effect.type === 'shield') return `${effect.amount} 護盾`;
        if (effect.type === 'draw') return `抽 ${effect.amount}`;
        return `療 ${effect.amount}`;
      }).join(' / ');
      const button = addButton(this, 73 + column * 231, 272 + row * 53, width, 44, `${index + 1}. ${card.name}　${effectSummary}`, () => {
        this.run = upgradeDeckCard(this.run, card.id);
        const upgraded = this.run.deck.find((item) => item.id === card.id);
        this.finishChoice(`${upgraded?.name ?? card.name}：${upgraded?.description ?? card.description}`);
      });
      button.container.setScale(0.94);
      for (const child of button.container.list) {
        if (child instanceof Phaser.GameObjects.Text) child.setFontSize(13).setWordWrapWidth(width - 16);
      }
      this.addChoice(button);
    });
    if (withBackButton) {
      const back = addButton(this, 76, 592, 150, 42, '返回補給選擇', () => this.showFinalRewardChoices());
      this.addChoice(back);
    }
  }

  private showFinalRewardChoices() {
    this.clearChoices();
    const options = [
      { label: '1. 添一張新卡', action: () => this.showNewCardChoices(true) },
      { label: '2. 強化一張牌', action: () => this.showUpgradeChoices(true) },
      { label: '3. 燈火療癒　・　恢復 20 點生命', action: () => {
        this.run = healAdventureRun(this.run, 20);
        this.finishChoice(`生命恢復至 ${this.run.playerHealth} / ${this.run.maxPlayerHealth}。`);
      } },
    ];
    options.forEach((option, index) => {
      const button = addButton(this, 340, 302 + index * 73, 600, 56, option.label, option.action, index === 2);
      this.addChoice(button);
    });
  }

  private finishChoice(message: string) {
    this.registry.set('adventureRun', this.run);
    this.clearChoices();
    addText(this, GAME_WIDTH / 2, 532, message, 17, '#e8dbbf', { fontFamily: SERIF, align: 'center' }).setOrigin(0.5);
    this.showContinueButton();
  }

  private showContinueButton() {
    const button = addButton(this, 524, 590, 232, 50, '繼續深入霧林', () => {
      this.run = advanceAdventure(this.run);
      this.registry.set('adventureRun', this.run);
      this.scene.start('BattleScene');
    }, true);
    this.addChoice(button);
  }

  private addChoice(button: ReturnType<typeof addButton>) {
    this.choiceElements.push(button.container, button.hitArea);
    this.choiceButtons.push(button);
    this.applyChoiceFocus();
  }

  private clearChoices() {
    for (const element of this.choiceElements) element.destroy();
    this.choiceElements = [];
    this.choiceButtons = [];
    this.selectedChoiceIndex = 0;
  }

  private handleChoiceKeydown(event: KeyboardEvent) {
    if (this.choiceButtons.length === 0) return;
    const number = Number(event.key);
    if (number >= 1 && number <= Math.min(9, this.choiceButtons.length)) {
      this.activateChoice(number - 1);
      return;
    }
    if (event.code === 'ArrowRight' || event.code === 'ArrowDown') {
      this.selectedChoiceIndex = (this.selectedChoiceIndex + 1) % this.choiceButtons.length;
      this.applyChoiceFocus();
      return;
    }
    if (event.code === 'ArrowLeft' || event.code === 'ArrowUp') {
      this.selectedChoiceIndex = (this.selectedChoiceIndex - 1 + this.choiceButtons.length) % this.choiceButtons.length;
      this.applyChoiceFocus();
      return;
    }
    if (event.code === 'Enter' || event.code === 'Space') this.activateChoice(this.selectedChoiceIndex);
  }

  private applyChoiceFocus() {
    this.choiceButtons.forEach((button, index) => button.container.setAlpha(index === this.selectedChoiceIndex ? 1 : 0.78));
  }

  private activateChoice(index: number) {
    const button = this.choiceButtons[index];
    if (!button) return;
    this.selectedChoiceIndex = index;
    button.hitArea.emit('pointerdown');
  }
}
