import Phaser from 'phaser';

export class BootScene extends Phaser.Scene {
  constructor() {
    super('BootScene');
  }

  preload() {
    this.load.image('forest-passage', '/assets/forest-passage.png');
    this.load.image('traveler-model', '/assets/characters/traveler.png');
    this.load.image('white-cat-front', '/assets/characters/white-cat-wanderer/front.png');
    this.load.image('white-cat-left', '/assets/characters/white-cat-wanderer/left.png');
    this.load.image('white-cat-right', '/assets/characters/white-cat-wanderer/right.png');
    this.load.image('white-cat-back', '/assets/characters/white-cat-wanderer/back.png');
    this.load.spritesheet('white-cat-action', '/assets/characters/white-cat-wanderer/action-atlas.png', {
      frameWidth: 512,
      frameHeight: 512,
    });
    this.load.spritesheet('white-cat-clean', 'assets/characters/white-cat-wanderer/action-atlas-clean.png', {
      frameWidth: 512,
      frameHeight: 512,
    });
    this.load.image('mist-far', 'assets/environment/mist-forest/far.png');
    this.load.image('mist-mid', 'assets/environment/mist-forest/mid.png');
    this.load.image('mist-fg', 'assets/environment/mist-forest/fg.png');
    this.load.image('forest-goblin-model', '/assets/characters/forest-goblin.png');
    this.load.image('fog-straw-doll-model', '/assets/characters/fog-straw-doll.svg');
    this.load.image('stone-gate-sentinel-model', '/assets/characters/stone-gate-sentinel.svg');
    this.load.image('mist-hound-model', '/assets/characters/mist-hound.png');
    this.load.image('ancient-guardian-model', '/assets/characters/ancient-guardian.png');
    this.load.video('opening-cinematic', '/assets/opening-cinematic.mp4', true);
  }

  create() {
    this.scene.start('MenuScene');
  }
}
