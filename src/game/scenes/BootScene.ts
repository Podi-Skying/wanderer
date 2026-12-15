import Phaser from 'phaser';

export class BootScene extends Phaser.Scene {
  constructor() {
    super('BootScene');
  }

  preload() {
    this.load.image('forest-passage', '/assets/forest-passage.png');
  }

  create() {
    this.scene.start('MenuScene');
  }
}
