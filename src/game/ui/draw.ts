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
export const SANS = '"Avenir Next", "PingFang TC", sans-serif';

export const UI_METRICS = {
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

export interface TravelerArt {
  body: Phaser.GameObjects.Container;
  glow: Phaser.GameObjects.Graphics;
}

export function drawTraveler(scene: Phaser.Scene, x: number, y: number): TravelerArt {
  const glow = scene.add.graphics().setPosition(x + 29, y - 35).setBlendMode(Phaser.BlendModes.ADD);
  glow.fillStyle(0xffb94e, 0.025);
  glow.fillCircle(0, 0, 150);
  glow.fillStyle(0xffb94e, 0.035);
  glow.fillCircle(0, 0, 100);
  glow.fillStyle(0xffd18a, 0.07);
  glow.fillCircle(0, 0, 52);

  const body = scene.add.container(x, y);
  if (scene.textures.exists('white-cat-front')) {
    glow.clear().setPosition(x + 42, y - 124);
    glow.fillStyle(0xffb94e, 0.035);
    glow.fillCircle(0, 0, 150);
    glow.fillStyle(0xffb94e, 0.055);
    glow.fillCircle(0, 0, 100);
    glow.fillStyle(0xffd18a, 0.09);
    glow.fillCircle(0, 0, 52);
    body.add(scene.add.image(0, 0, 'white-cat-front').setOrigin(0.5, 1).setDisplaySize(238 * (656 / 599), 238));
    return { body, glow };
  }
  if (scene.textures.exists('traveler-model')) {
    body.add(scene.add.image(0, -59, 'traveler-model').setDisplaySize(225, 281));
    return { body, glow };
  }

  const shadow = scene.add.ellipse(0, 52, 112, 25, 0x080d11, 0.55);
  const cloak = scene.add.graphics();
  cloak.fillStyle(0x17252c, 1);
  cloak.fillPoints([
    { x: -38, y: -31 }, { x: -28, y: -50 }, { x: 0, y: -60 }, { x: 28, y: -47 },
    { x: 43, y: -22 }, { x: 54, y: 48 }, { x: 19, y: 37 }, { x: 0, y: 54 },
    { x: -19, y: 37 }, { x: -52, y: 47 },
  ], true);
  cloak.fillStyle(0x263a40, 1);
  cloak.fillPoints([{ x: -24, y: -35 }, { x: 0, y: -54 }, { x: 25, y: -34 }, { x: 32, y: 22 }, { x: 0, y: 44 }, { x: -34, y: 22 }], true);
  cloak.fillStyle(0xb58c5f, 0.9);
  cloak.fillPoints([{ x: -23, y: -33 }, { x: 0, y: -48 }, { x: 23, y: -32 }, { x: 15, y: -17 }, { x: 0, y: -26 }, { x: -15, y: -17 }], true);

  const hood = scene.add.graphics();
  hood.fillStyle(0x17252c, 1);
  hood.fillPoints([{ x: -27, y: -54 }, { x: -18, y: -80 }, { x: 1, y: -92 }, { x: 22, y: -78 }, { x: 31, y: -48 }, { x: 0, y: -35 }], true);
  hood.fillStyle(0xc89a68, 1);
  hood.fillCircle(1, -64, 20);
  hood.fillStyle(0x233037, 1);
  hood.fillPoints([{ x: -21, y: -71 }, { x: 1, y: -88 }, { x: 25, y: -72 }, { x: 23, y: -63 }, { x: 1, y: -73 }, { x: -21, y: -61 }], true);
  hood.fillStyle(0x142126, 1);
  hood.fillRect(-16, -60, 34, 13);
  hood.fillStyle(0xf0c780, 0.9);
  hood.fillCircle(-7, -56, 2);
  hood.fillCircle(8, -56, 2);

  const lantern = scene.add.graphics();
  lantern.lineStyle(3, 0xb88847, 1);
  lantern.strokeRoundedRect(44, -4, 18, 27, 5);
  lantern.lineBetween(48, -4, 49, -12);
  lantern.lineBetween(58, -4, 58, -12);
  lantern.lineStyle(2, 0xd7a552, 0.9);
  lantern.lineBetween(49, -12, 58, -12);
  lantern.fillStyle(0xffba4d, 0.95);
  lantern.fillRoundedRect(48, 2, 10, 16, 4);
  lantern.fillStyle(0xffdd8a, 0.9);
  lantern.fillCircle(53, 9, 4);
  lantern.fillStyle(0xffe9b1, 0.9);
  lantern.fillTriangle(53, -3, 49, 5, 57, 5);

  const hand = scene.add.graphics();
  hand.fillStyle(0xc89a68, 1);
  hand.fillCircle(40, 4, 7);
  hand.fillStyle(0x1b2c32, 1);
  hand.fillPoints([{ x: 26, y: -14 }, { x: 40, y: -8 }, { x: 38, y: 3 }, { x: 28, y: -1 }], true);
  body.add([shadow, cloak, hood, hand, lantern]);
  return { body, glow };
}

export function drawGoblin(scene: Phaser.Scene, x: number, y: number, textureKey = 'forest-goblin-model') {
  const body = scene.add.container(x, y);
  if (scene.textures.exists(textureKey)) {
    const isLarge = textureKey === 'ancient-guardian-model';
    const isHound = textureKey === 'mist-hound-model';
    const width = isLarge ? 310 : isHound ? 270 : 225;
    const height = isLarge ? 388 : isHound ? 337 : 281;
    body.add(scene.add.image(0, isLarge ? -78 : -58, textureKey).setDisplaySize(width, height));
    return body;
  }
  const art = scene.add.graphics();
  art.fillStyle(0x080d11, 0.52);
  art.fillEllipse(0, 58, 142, 28);
  art.fillStyle(0x514259, 1);
  art.fillPoints([{ x: -43, y: 13 }, { x: -32, y: -35 }, { x: 0, y: -54 }, { x: 32, y: -35 }, { x: 42, y: 16 }, { x: 18, y: 48 }, { x: -20, y: 46 }], true);
  art.fillStyle(0x72607b, 0.98);
  art.fillPoints([{ x: -31, y: -34 }, { x: -57, y: -58 }, { x: -45, y: -13 }, { x: -21, y: -14 }], true);
  art.fillPoints([{ x: 31, y: -34 }, { x: 57, y: -58 }, { x: 45, y: -13 }, { x: 21, y: -14 }], true);
  art.fillStyle(0x332d3d, 1);
  art.fillPoints([{ x: -30, y: -28 }, { x: 0, y: -54 }, { x: 31, y: -27 }, { x: 23, y: -5 }, { x: 0, y: 2 }, { x: -25, y: -5 }], true);
  art.fillStyle(0xffc86d, 1);
  art.fillCircle(-12, -18, 4);
  art.fillCircle(13, -18, 4);
  art.fillStyle(0x17151e, 1);
  art.fillCircle(-12, -18, 1.5);
  art.fillCircle(13, -18, 1.5);
  art.lineStyle(3, 0x9c7e63, 0.95);
  art.lineBetween(-11, 6, 11, 6);
  art.fillStyle(0x713c48, 0.95);
  art.fillPoints([{ x: -22, y: 0 }, { x: 22, y: 0 }, { x: 34, y: 27 }, { x: 0, y: 49 }, { x: -35, y: 27 }], true);
  art.fillStyle(0x9a6270, 0.7);
  art.fillTriangle(-15, 7, 0, 40, 3, 4);
  art.fillStyle(0x25202c, 1);
  art.fillRoundedRect(-33, 40, 24, 21, 7);
  art.fillRoundedRect(10, 40, 24, 21, 7);

  const staff = scene.add.graphics();
  staff.lineStyle(8, 0x644a34, 1);
  staff.lineBetween(53, -64, 79, 70);
  staff.lineStyle(3, 0x94714d, 0.85);
  staff.lineBetween(54, -63, 80, 71);
  staff.fillStyle(0xd5a766, 0.8);
  staff.fillCircle(53, -64, 8);
  staff.fillStyle(0xf2b65b, 0.85);
  staff.fillCircle(53, -64, 3);
  body.add([art, staff]);
  return body;
}
