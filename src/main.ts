import Phaser from 'phaser';
import { gameConfig } from './game/config';
import './styles.css';

const game = new Phaser.Game(gameConfig);

const handleVisibilityChange = () => {
  if (document.hidden) {
    game.loop.sleep();
  } else {
    game.loop.wake();
  }
};
document.addEventListener('visibilitychange', handleVisibilityChange);

if (import.meta.hot) {
  import.meta.hot.dispose(() => {
    document.removeEventListener('visibilitychange', handleVisibilityChange);
    game.destroy(true);
  });
}
