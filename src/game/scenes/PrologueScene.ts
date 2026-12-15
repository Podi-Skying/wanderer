import Phaser from 'phaser';
import { GAME_HEIGHT, GAME_WIDTH } from '../config';
import { addButton } from '../ui/draw';

export class PrologueScene extends Phaser.Scene {
  constructor() {
    super('PrologueScene');
  }

  create() {
    this.cameras.main.setBackgroundColor('#0b1016');
    const video = this.add.video(GAME_WIDTH / 2, GAME_HEIGHT / 2, 'opening-cinematic')
      .setOrigin(0.5)
      .setDisplaySize(GAME_WIDTH, GAME_HEIGHT)
      .setMute(true)
      .setDepth(0);

    let returnedToMenu = false;
    const returnToMenu = () => {
      if (returnedToMenu) return;
      returnedToMenu = true;
      video.stop();
      this.scene.start('MenuScene');
    };

    video.once('complete', returnToMenu);
    video.once('error', returnToMenu);
    video.once('created', () => video.setDisplaySize(GAME_WIDTH, GAME_HEIGHT));
    video.play(false);

    const skipButton = addButton(this, 1_112, 650, 132, 42, '略過序章', returnToMenu);
    skipButton.container.setDepth(2);
    skipButton.hitArea.setDepth(3);
    this.input.keyboard?.once('keydown-ESC', returnToMenu);
    this.input.keyboard?.once('keydown-SPACE', returnToMenu);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => video.stop());
  }
}
