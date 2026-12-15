import Phaser from 'phaser';

export class BootScene extends Phaser.Scene {
  constructor() {
    super('BootScene');
  }

  preload() {
    this.load.image('forest-passage', '/assets/forest-passage.png');
    this.load.image('traveler-model', '/assets/characters/traveler.png');
    this.load.image('forest-goblin-model', '/assets/characters/forest-goblin.png');
    this.load.image('mist-hound-model', '/assets/characters/mist-hound.png');
    this.load.image('ancient-guardian-model', '/assets/characters/ancient-guardian.png');
    this.load.video('opening-cinematic', '/assets/opening-cinematic.mp4', true);
  }

  create() {
    this.scene.start('MenuScene');
  }
}
