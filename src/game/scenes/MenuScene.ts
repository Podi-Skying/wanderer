import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import {
  clearAdventureCheckpoint, createAdventureRun, loadAdventureCheckpoint, loadAdventureProfile,
} from '../systems/adventure';
import { nightAt } from '../data/nights';
import { nightIndexOf } from '../systems/journey';
import { addButton, addText, COLORS, drawPanel, SERIF } from '../ui/draw';

export class MenuScene extends Phaser.Scene {
  constructor() {
    super('MenuScene');
  }

  create() {
    const profile = loadAdventureProfile();
    const checkpoint = loadAdventureCheckpoint();
    this.registry.set('adventureProfile', profile);
    const backdrop = this.textures.exists('forest-passage')
      ? this.add.image(GAME_WIDTH / 2, GAME_HEIGHT / 2, 'forest-passage').setDisplaySize(1_440, 810)
      : this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, COLORS.ink);
    backdrop.setDepth(-5);

    const veil = this.add.graphics().setDepth(-4);
    veil.fillStyle(0x11171d, 0.32);
    veil.fillRect(0, 0, GAME_WIDTH, GAME_HEIGHT);
    veil.fillStyle(0x11171d, 0.58);
    veil.fillRect(0, 0, 620, GAME_HEIGHT);
    veil.fillStyle(0x11171d, 0.16);
    veil.fillRect(0, 0, GAME_WIDTH, 120);

    const lanternGlow = this.add.graphics().setPosition(311, 372).setBlendMode(Phaser.BlendModes.ADD);
    lanternGlow.fillStyle(0xffb956, 0.045);
    lanternGlow.fillCircle(0, 0, 150);
    lanternGlow.fillStyle(0xffc26a, 0.06);
    lanternGlow.fillCircle(0, 0, 80);
    if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      this.tweens.add({ targets: lanternGlow, alpha: { from: 0.8, to: 0.45 }, duration: 2_700, yoyo: true, repeat: -1 });
    }
    if (this.textures.exists('white-cat-turn-front')) {
      // 設定圖的正面白貓當主視覺，提燈的光暈就在旁邊
      this.add.image(875, 640, 'white-cat-turn-front').setOrigin(0.5, 1).setScale(0.66).setDepth(-2).setAlpha(0.97);
    } else if (this.textures.exists('white-cat-clean')) {
      this.add.image(875, 625, 'white-cat-clean', 0)
        .setOrigin(0.5, 1).setScale(0.87).setDepth(-2).setAlpha(0.96);
    }

    addText(this, 112, 174, '千夜之境　・　序章', 16, '#d2b77d', {
      fontFamily: SERIF,
      letterSpacing: 4,
    });
    addText(this, 104, 213, '千夜旅人', 77, '#f4e6c9', {
      fontFamily: SERIF,
      fontStyle: '600',
      shadow: { color: '#100e12', blur: 18, fill: true, offsetX: 0, offsetY: 5 },
    });
    this.add.text(113, 303, 'THOUSAND NIGHTS WANDERER', {
      fontFamily: 'Georgia, serif',
      fontSize: '15px',
      color: '#cdbb98',
      letterSpacing: 4,
    });

    const divider = this.add.graphics();
    divider.lineStyle(1, 0xd9a862, 0.68);
    divider.lineBetween(114, 346, 334, 346);
    divider.fillStyle(0xf0c77e, 0.95);
    divider.fillCircle(224, 346, 3);

    addText(this, 112, 374, '霧林邊境，通往停在第一千夜的沙城。', 18, '#f0e8d8', {
      fontFamily: SERIF,
    });
    addText(this, 114, 419, '每個區域都是說書人未完的故事；燈臺是他留下的燈。', 13, '#d0c4ad', {
      fontFamily: SERIF,
    });

    const resumeNight = checkpoint ? nightAt(nightIndexOf(checkpoint.run)) : null;
    addText(this, 114, 459, resumeNight
      ? `星沙 ${profile.starSand}　・　旅途停在${resumeNight.ordinal}　${resumeNight.area}`
      : `星沙 ${profile.starSand}　・　本機保存`, 14, '#d2b77d', { fontFamily: SERIF });

    const startAdventure = () => {
      this.registry.set('adventureRun', checkpoint?.run ?? createAdventureRun());
      if (checkpoint) this.registry.set('adventureProfile', checkpoint.profile);
      else clearAdventureCheckpoint();
      this.cameras.main.fadeOut(280, 12, 18, 22);
      // 七夜都在 NightScene；存檔裡的 nightIndex 決定從哪一夜開始
      this.time.delayedCall(280, () => this.scene.start('NightScene'));
    };

    const button = addButton(this, 111, 498, 240, 58, checkpoint ? '從燈臺繼續' : '踏上七夜旅程', startAdventure, true);
    button.container.setDepth(5);
    button.hitArea.setDepth(6);

    const prologueButton = addButton(this, 367, 498, 161, 58, '重播序章', () => {
      this.scene.start('PrologueScene');
    });
    prologueButton.container.setDepth(5);
    prologueButton.hitArea.setDepth(6);

    drawPanel(this, 108, 592, 420, 67, 0x17242a, 0.76, 13);
    addText(this, 128, 607, '橫向捲軸　・　即時動作戰鬥', 16, '#e5e0d5', { fontFamily: SERIF });
    addText(this, 128, 631, 'A / D 移動　・　Space 跳躍　・　Shift 閃避　・　X 提燈斬　・　C 星火', 13, '#b8b4ad', { fontFamily: SERIF });

    addText(this, 1_155, 663, '第一章　霧林之門', 15, '#dfd0b1', {
      fontFamily: SERIF,
      align: 'right',
    }).setOrigin(1, 0.5);
    addText(this, GAME_WIDTH / 2, 696, '一盞燈，照亮未完的夜', 13, '#d2c5ad', {
      fontFamily: SERIF,
      align: 'center',
    }).setOrigin(0.5).setAlpha(0.72);

    this.input.keyboard?.once('keydown-ENTER', startAdventure);
    this.input.keyboard?.once('keydown-SPACE', startAdventure);
    this.cameras.main.fadeIn(450, 8, 13, 17);
  }
}
