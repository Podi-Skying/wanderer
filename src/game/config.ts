import Phaser from 'phaser';
import { BootScene } from './scenes/BootScene';
import { MenuScene } from './scenes/MenuScene';
import { PrologueScene } from './scenes/PrologueScene';
import { ForestExploreScene } from './scenes/ForestExploreScene';
import { ActionAdventureScene } from './scenes/ActionAdventureScene';
import { NightOneScene } from './scenes/NightOneScene';
import { BattleScene } from './scenes/BattleScene';
import { RewardScene } from './scenes/RewardScene';
import { RunSummaryScene } from './scenes/RunSummaryScene';

export const GAME_WIDTH = 1280;
export const GAME_HEIGHT = 720;

export const gameConfig: Phaser.Types.Core.GameConfig = {
  type: Phaser.AUTO,
  parent: 'game',
  width: GAME_WIDTH,
  height: GAME_HEIGHT,
  backgroundColor: '#11171d',
  scale: {
    mode: Phaser.Scale.FIT,
    autoCenter: Phaser.Scale.CENTER_BOTH,
    width: GAME_WIDTH,
    height: GAME_HEIGHT,
  },
  render: {
    antialias: true,
    roundPixels: false,
    powerPreference: 'high-performance',
  },
  input: {
    activePointers: 3,
    touch: { capture: true },
    gamepad: true,
  },
  physics: {
    default: 'arcade',
    arcade: { gravity: { x: 0, y: 1_100 }, debug: false },
  },
  scene: [BootScene, MenuScene, PrologueScene, ForestExploreScene, NightOneScene, ActionAdventureScene, BattleScene, RewardScene, RunSummaryScene],
  banner: false,
};
