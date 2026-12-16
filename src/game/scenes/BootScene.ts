import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';

export class BootScene extends Phaser.Scene {
  constructor() {
    super('BootScene');
  }

  preload() {
    this.showLoading();
    this.load.image('forest-passage', 'assets/forest-passage.png');
    this.load.image('traveler-model', 'assets/characters/traveler.png');
    this.load.image('white-cat-front', 'assets/characters/white-cat-wanderer/front.png');
    this.load.image('white-cat-left', 'assets/characters/white-cat-wanderer/left.png');
    this.load.image('white-cat-right', 'assets/characters/white-cat-wanderer/right.png');
    this.load.image('white-cat-back', 'assets/characters/white-cat-wanderer/back.png');
    // 舊版有灰底的 action-atlas.png（2.7 MB）改由 ActionAdventureScene 自己載入，七夜旅程用不到
    this.load.spritesheet('white-cat-clean', 'assets/characters/white-cat-wanderer/action-atlas-clean.png', {
      frameWidth: 512,
      frameHeight: 512,
    });
    // Kai 的拆件圖切成的骨架部件（art/scripts/parts_*.py），七夜裡的白貓用這套
    this.load.atlas('white-cat-parts', 'assets/characters/white-cat-wanderer/rig/cat-parts.png', 'assets/characters/white-cat-wanderer/rig/cat-parts.json');
    // Kai 的設定圖去背後的正面、背面（art/scripts/turnaround-*.py）
    this.load.image('white-cat-turn-front', 'assets/characters/white-cat-wanderer/turnaround/cat-front.png');
    this.load.image('white-cat-turn-back', 'assets/characters/white-cat-wanderer/turnaround/cat-back.png');
    this.load.image('mist-far', 'assets/environment/mist-forest/far.png');
    this.load.image('mist-mid', 'assets/environment/mist-forest/mid.png');
    this.load.image('mist-fg', 'assets/environment/mist-forest/fg.png');
    this.load.image('forest-goblin-model', 'assets/characters/forest-goblin.png');
    this.load.image('fog-straw-doll-model', 'assets/characters/fog-straw-doll.svg');
    this.load.image('stone-gate-sentinel-model', 'assets/characters/stone-gate-sentinel.svg');
    this.load.image('mist-hound-model', 'assets/characters/mist-hound.png');
    this.load.image('ancient-guardian-model', 'assets/characters/ancient-guardian.png');
    this.load.video('opening-cinematic', 'assets/opening-cinematic.mp4', true);
  }

  create() {
    this.scene.start('MenuScene');
  }

  /** 載入畫面：一條燈火慢慢點亮；有素材載不到也照常進主選單（各場景會先檢查素材是否存在） */
  private showLoading() {
    const cx = GAME_WIDTH / 2;
    const cy = GAME_HEIGHT / 2;
    this.cameras.main.setBackgroundColor('#080c10');
    const title = this.add.text(cx, cy - 60, '千夜旅人', {
      fontFamily: '"Noto Serif TC", "Songti TC", serif', fontSize: '34px', color: '#f1e7d0',
    }).setOrigin(0.5);
    const label = this.add.text(cx, cy + 46, '點燈中', {
      fontFamily: '"Noto Serif TC", "Songti TC", serif', fontSize: '15px', color: '#cdbb98',
    }).setOrigin(0.5);
    const bar = this.add.graphics();
    const glow = this.add.circle(cx - 160, cy + 8, 10, 0xf1c66d, 0.9).setBlendMode(Phaser.BlendModes.ADD);
    const draw = (progress: number) => {
      bar.clear();
      bar.fillStyle(0x1c242a, 1).fillRoundedRect(cx - 160, cy + 4, 320, 8, 4);
      bar.fillStyle(0xf1c66d, 1).fillRoundedRect(cx - 160, cy + 4, 320 * progress, 8, 4);
      glow.setX(cx - 160 + 320 * progress);
      label.setText(`點燈中　${Math.round(progress * 100)}%`);
    };
    draw(0);
    this.load.on(Phaser.Loader.Events.PROGRESS, draw);
    this.load.on(Phaser.Loader.Events.FILE_LOAD_ERROR, (file: Phaser.Loader.File) => {
      console.warn(`素材載不到：${file.key}（${String(file.url)}）`);
    });
    this.load.once(Phaser.Loader.Events.COMPLETE, () => {
      title.destroy();
      label.destroy();
      bar.destroy();
      glow.destroy();
    });
  }
}
