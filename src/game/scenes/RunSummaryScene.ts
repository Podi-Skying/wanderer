import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { addButton, addText, COLORS, drawPanel, SERIF } from '../ui/draw';
import { createAdventureProfile, type AdventureProfile, type AdventureRun } from '../systems/adventure';
import { ENCOUNTERS } from '../data/enemies';

export class RunSummaryScene extends Phaser.Scene {
  constructor() {
    super('RunSummaryScene');
  }

  create() {
    const run = this.registry.get('adventureRun') as AdventureRun;
    const profile = (this.registry.get('adventureProfile') as AdventureProfile | undefined) ?? createAdventureProfile();
    this.registry.set('adventureProfile', profile);
    const won = run.status === 'victory';
    const currentEncounter = ENCOUNTERS[Math.min(run.stageIndex, ENCOUNTERS.length - 1)];
    // 七夜旅程（NightScene）走完時有 nightIndex
    const journey = run.nightIndex !== undefined;
    const backdrop = this.textures.exists('forest-passage')
      ? this.add.image(GAME_WIDTH / 2, GAME_HEIGHT / 2, 'forest-passage').setDisplaySize(1_440, 810)
      : this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, COLORS.ink);
    backdrop.setDepth(-3);
    if (backdrop instanceof Phaser.GameObjects.Image) backdrop.setTint(won ? 0xd6b87d : 0x677080);
    this.add.rectangle(GAME_WIDTH / 2, GAME_HEIGHT / 2, GAME_WIDTH, GAME_HEIGHT, 0x0c1118, 0.62).setDepth(-2);
    drawPanel(this, 350, 125, 580, 470, 0x11191f, 0.96, 22);
    if (won && journey && this.textures.exists('white-cat-turn-back')) {
      // 旅程走完：白貓背對著我們，走向天亮
      const glow = this.add.circle(1_095, 300, 180, 0xf3d394, 0.16).setBlendMode(Phaser.BlendModes.ADD).setDepth(-1);
      const cat = this.add.image(1_095, 690, 'white-cat-turn-back').setOrigin(0.5, 1).setScale(0.62).setTint(0xfff0d6).setAlpha(0);
      this.tweens.add({ targets: cat, alpha: 1, y: 680, duration: 1_400, ease: 'Sine.easeOut' });
      this.tweens.add({ targets: glow, alpha: { from: 0.08, to: 0.2 }, duration: 2_600, yoyo: true, repeat: -1 });
    }

    addText(this, GAME_WIDTH / 2, 178, won ? (journey ? '第七夜　・　未眠宮' : '第五夜　・　霧林盡頭') : `第 ${currentEncounter.night} 夜　・　${currentEncounter.areaName}`, 16, '#d2b77d', {
      fontFamily: SERIF, align: 'center', letterSpacing: 2,
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 226, won ? (journey ? '第一千零一夜，天亮了' : '千夜之門已然開啟') : '燈火尚存於故事之中', 34, won ? '#f4e6c9' : '#e5b2a5', {
      fontFamily: SERIF, align: 'center', fontStyle: '600',
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 291, won
      ? (journey ? '未眠之王睡著了。沙城沒有消失，說書人的故事終於說完。' : '古樹守望者垂下枝冠，遠方的夜色終於顯露星光。')
      : `旅人在第 ${run.stageIndex + 1} 戰倒下。下一次出發時，牌組與生命會重新開始。`, 16, '#d8cbb5', {
      fontFamily: SERIF, align: 'center', wordWrap: { width: 490 },
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 359, `本次旅程取得　${run.earnedStarSand} 星沙`, 18, '#e6c27e', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 397, `目前持有　${profile.starSand} 星沙　・　完成旅程 ${profile.completedRuns} 次`, 15, '#cfc5b2', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5);
    addText(this, GAME_WIDTH / 2, 440, profile.unlockedChapters.includes('stone-gate-breath')
      ? '已獲得篇章　「石門之息」　・　星沙保存在本機'
      : '星沙保存在這台裝置的瀏覽器中。', 13, '#9eaaad', {
      fontFamily: SERIF, align: 'center',
    }).setOrigin(0.5);

    const button = addButton(this, 524, 492, 232, 54, '返回序章', () => this.scene.start('MenuScene'), true);
    button.container.setDepth(5);
    button.hitArea.setDepth(6);
    this.input.keyboard?.once('keydown-ENTER', () => this.scene.start('MenuScene'));
    this.input.keyboard?.once('keydown-SPACE', () => this.scene.start('MenuScene'));
    this.cameras.main.fadeIn(400, 8, 13, 17);
  }
}
