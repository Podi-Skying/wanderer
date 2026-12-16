import Phaser from 'phaser';

export const COLORS = {
  ink: 0x111722,
  panel: 0x111722,
  panelRaised: 0x252b48,
  border: 0xc6a568,
  paper: 0xe5e0d5,
  muted: 0xb4b4ad,
  amber: 0xf1c66d,
  gold: 0xc6a568,
  teal: 0x79b4a4,
  violet: 0x8976af,
  red: 0xc97878,
  health: 0xc97878,
  energy: 0xf1c66d,
};

export const SERIF = '"Songti TC", "Noto Serif TC", Georgia, serif';

const UI_METRICS = {
  safeMargin: 26,
  compactGap: 8,
  panelRadius: 12,
  panelStroke: 1,
  smallText: 12,
  bodyText: 14,
  sectionText: 16,
} as const;

export function addText(
  scene: Phaser.Scene,
  x: number,
  y: number,
  value: string,
  size: number,
  color = '#f1e7d0',
  options: Phaser.Types.GameObjects.Text.TextStyle = {},
) {
  return scene.add.text(x, y, value, {
    fontFamily: SERIF,
    fontSize: `${size}px`,
    color,
    ...options,
  });
}

export function drawPanel(
  scene: Phaser.Scene,
  x: number,
  y: number,
  width: number,
  height: number,
  fill = COLORS.panel,
  alpha = 0.86,
  radius = 18,
) {
  const panel = scene.add.graphics();
  panel.fillStyle(fill, alpha);
  panel.fillRoundedRect(x, y, width, height, radius);
  panel.lineStyle(UI_METRICS.panelStroke, COLORS.border, 0.38);
  panel.strokeRoundedRect(x, y, width, height, radius);
  return panel;
}

export function addButton(
  scene: Phaser.Scene,
  x: number,
  y: number,
  width: number,
  height: number,
  label: string,
  action: () => void,
  primary = false,
) {
  const container = scene.add.container(x, y);
  const fill = primary ? 0x7f5532 : 0x202e31;
  const stroke = primary ? COLORS.amber : 0xc1aa7d;
  const background = scene.add.graphics();
  background.fillStyle(fill, 0.98);
  background.fillRoundedRect(0, 0, width, height, 12);
  background.lineStyle(1.5, stroke, 0.7);
  background.strokeRoundedRect(0, 0, width, height, 12);
  const text = addText(scene, width / 2, height / 2, label, 20, '#f7eddb', {
    fontFamily: SERIF,
    fontStyle: '600',
    align: 'center',
  }).setOrigin(0.5);
  container.add([background, text]);
  const hitArea = scene.add.zone(x, y, width, height).setOrigin(0).setInteractive({ useHandCursor: true });
  hitArea.on('pointerover', () => container.setScale(1.025));
  hitArea.on('pointerout', () => container.setScale(1));
  hitArea.on('pointerdown', action);
  return { container, hitArea };
}
