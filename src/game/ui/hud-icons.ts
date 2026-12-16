import Phaser from 'phaser';

type Point = { x: number; y: number };

function trace(graphics: Phaser.GameObjects.Graphics, points: Point[], color: number, width = 2, close = false, alpha = 1) {
  graphics.lineStyle(width, color, alpha);
  graphics.strokePoints(points, close);
}

export function drawStarfireIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xf4b85e) {
  const r = size;
  const flame = [
    { x, y: y - r },
    { x: x + r * 0.16, y: y - r * 0.48 },
    { x: x + r * 0.72, y: y - r * 0.73 },
    { x: x + r * 0.54, y: y - r * 0.08 },
    { x: x + r * 0.88, y: y + r * 0.4 },
    { x: x + r * 0.48, y: y + r * 0.86 },
    { x: x - r * 0.48, y: y + r * 0.86 },
    { x: x - r * 0.88, y: y + r * 0.36 },
    { x: x - r * 0.45, y: y - r * 0.06 },
    { x: x - r * 0.28, y: y - r * 0.5 },
  ];
  graphics.fillStyle(color, 0.18);
  graphics.fillPoints(flame, true);
  trace(graphics, flame, color, 2.2, true, 0.98);
  trace(graphics, flame.map((point, index) => ({
    x: point.x + (index % 2 ? 1 : -0.7),
    y: point.y + (index % 3 ? 0.6 : -0.7),
  })), 0xffe4a5, 0.9, true, 0.7);
  const ember = [
    { x, y: y + r * 0.52 },
    { x: x + r * 0.24, y: y + r * 0.12 },
    { x: x + r * 0.17, y: y + r * 0.52 },
    { x, y: y + r * 0.7 },
    { x: x - r * 0.2, y: y + r * 0.48 },
    { x: x - r * 0.1, y: y + r * 0.18 },
  ];
  graphics.fillStyle(0xffe0a0, 0.9);
  graphics.fillPoints(ember, true);
  trace(graphics, [
    { x: x - r * 1.1, y: y - r * 0.35 },
    { x: x - r * 1.35, y: y - r * 0.58 },
    { x: x - r * 1.18, y: y - r * 0.82 },
  ], color, 1.4);
  trace(graphics, [
    { x: x + r * 1.08, y: y - r * 0.4 },
    { x: x + r * 1.34, y: y - r * 0.66 },
    { x: x + r * 1.18, y: y - r * 0.9 },
  ], color, 1.4);
}

export function drawHeartIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xe49a87) {
  const r = size;
  const heart = [
    { x: x - r, y: y - r * 0.28 },
    { x: x - r * 0.98, y: y - r * 0.66 },
    { x: x - r * 0.61, y: y - r * 0.94 },
    { x: x - r * 0.2, y: y - r * 0.82 },
    { x, y: y - r * 0.52 },
    { x: x + r * 0.26, y: y - r * 0.83 },
    { x: x + r * 0.67, y: y - r * 0.91 },
    { x: x + r, y: y - r * 0.53 },
    { x: x + r * 0.92, y: y - r * 0.12 },
    { x: x + r * 0.54, y: y + r * 0.42 },
    { x: x + r * 0.04, y: y + r },
    { x: x - r * 0.51, y: y + r * 0.43 },
    { x: x - r * 0.9, y: y - r * 0.02 },
  ];
  graphics.fillStyle(color, 0.12);
  graphics.fillPoints(heart, true);
  trace(graphics, heart, color, 2, true);
  trace(graphics, heart.map((point, index) => ({
    x: point.x + (index % 2 ? 0.8 : -0.5),
    y: point.y + (index % 3 ? -0.4 : 0.7),
  })), 0xffded0, 0.85, true, 0.65);
}

export function drawShieldIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0x83c5b4) {
  const r = size;
  const shield = [
    { x, y: y - r },
    { x: x + r * 0.84, y: y - r * 0.65 },
    { x: x + r * 0.72, y: y + r * 0.14 },
    { x: x + r * 0.38, y: y + r * 0.69 },
    { x: x - r * 0.08, y: y + r },
    { x: x - r * 0.55, y: y + r * 0.63 },
    { x: x - r * 0.86, y: y + r * 0.05 },
    { x: x - r * 0.76, y: y - r * 0.66 },
  ];
  graphics.fillStyle(color, 0.12);
  graphics.fillPoints(shield, true);
  trace(graphics, shield, color, 2, true);
  trace(graphics, [
    { x: x - r * 0.38, y: y - r * 0.05 },
    { x: x - r * 0.08, y: y + r * 0.24 },
    { x: x + r * 0.43, y: y - r * 0.36 },
  ], 0xd8f0d8, 1.4);
}

export function drawDrawPileIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xe1c993) {
  const r = size;
  graphics.lineStyle(1.8, color, 0.92);
  graphics.strokeRoundedRect(x - r * 0.75, y - r * 0.72, r * 1.12, r * 1.46, 2.5);
  graphics.lineStyle(1.8, color, 0.72);
  graphics.strokeRoundedRect(x - r * 0.46, y - r * 0.9, r * 1.18, r * 1.5, 2.5);
  graphics.lineStyle(2, color, 0.98);
  graphics.strokeRoundedRect(x - r * 0.12, y - r, r * 1.2, r * 1.52, 2.5);
  trace(graphics, [
    { x: x + r * 0.14, y: y - r * 0.34 },
    { x: x + r * 0.78, y: y - r * 0.36 },
  ], 0xffe9ba, 1.1);
  trace(graphics, [
    { x: x + r * 0.16, y: y - r * 0.08 },
    { x: x + r * 0.62, y: y - r * 0.1 },
  ], 0xffe9ba, 0.9, false, 0.72);
}

export function drawDiscardPileIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xb9a9d5) {
  const r = size;
  const card = [
    { x: x - r * 0.58, y: y - r * 0.88 },
    { x: x + r * 0.32, y: y - r * 0.84 },
    { x: x + r * 0.62, y: y - r * 0.52 },
    { x: x + r * 0.58, y: y + r * 0.58 },
    { x: x - r * 0.58, y: y + r * 0.62 },
  ];
  trace(graphics, card, color, 1.9, true);
  trace(graphics, [
    { x: x + r * 0.32, y: y - r * 0.82 },
    { x: x + r * 0.3, y: y - r * 0.5 },
    { x: x + r * 0.6, y: y - r * 0.5 },
  ], color, 1.4);
  trace(graphics, [
    { x: x, y: y - r * 0.16 },
    { x: x, y: y + r * 0.38 },
  ], 0xe4d9f2, 1.8);
  trace(graphics, [
    { x: x - r * 0.24, y: y + r * 0.14 },
    { x: x, y: y + r * 0.4 },
    { x: x + r * 0.25, y: y + r * 0.13 },
  ], 0xe4d9f2, 1.7);
}

export function drawAttackIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xf2b967) {
  const r = size;
  const blade = [
    { x: x - r * 0.82, y: y + r * 0.76 },
    { x: x - r * 0.48, y: y + r * 0.34 },
    { x: x + r * 0.42, y: y - r * 0.72 },
    { x: x + r * 0.9, y: y - r * 1.02 },
    { x: x + r * 0.58, y: y - r * 0.42 },
    { x: x - r * 0.26, y: y + r * 0.58 },
  ];
  trace(graphics, blade, color, 2.1, true);
  trace(graphics, [
    { x: x - r * 0.65, y: y + r * 0.24 },
    { x: x - r * 0.02, y: y + r * 0.72 },
    { x: x + r * 0.2, y: y + r * 0.44 },
  ], color, 2);
  trace(graphics, [
    { x: x - r * 0.95, y: y + r * 0.35 },
    { x: x - r * 0.42, y: y + r * 0.82 },
  ], 0xffe7b1, 0.9, false, 0.7);
}

export function drawClockIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xe4d0a4) {
  const r = size;
  const ring = Array.from({ length: 15 }, (_, index) => {
    const angle = (Math.PI * 2 * index) / 15 - Math.PI / 2;
    const wobble = index % 3 === 0 ? 1.04 : index % 2 === 0 ? 0.97 : 1;
    return { x: x + Math.cos(angle) * r * wobble, y: y + Math.sin(angle) * r * wobble };
  });
  trace(graphics, ring, color, 1.7, true);
  trace(graphics, [
    { x: x - r * 0.06, y: y - r * 0.04 },
    { x: x - r * 0.04, y: y - r * 0.48 },
    { x: x + r * 0.38, y: y - r * 0.18 },
  ], color, 1.8);
  graphics.fillStyle(color, 0.9);
  graphics.fillCircle(x, y, 1.5);
}

export function drawRegenerationIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xd8c491) {
  const r = size;
  const arc = Array.from({ length: 10 }, (_, index) => {
    const angle = Math.PI * (0.14 + (1.48 * index) / 9);
    const wobble = index % 3 === 0 ? 1.04 : 0.98;
    return { x: x + Math.cos(angle) * r * wobble, y: y + Math.sin(angle) * r * wobble };
  });
  trace(graphics, arc, color, 1.8);
  trace(graphics, [
    { x: x - r * 0.65, y: y - r * 0.55 },
    { x: x - r * 0.98, y: y - r * 0.58 },
    { x: x - r * 0.88, y: y - r * 0.21 },
  ], color, 1.8);
  trace(graphics, [
    { x: x + r * 0.36, y: y - r * 0.1 },
    { x: x + r * 0.36, y: y + r * 0.36 },
  ], color, 1.3);
  trace(graphics, [
    { x: x + r * 0.16, y: y + r * 0.12 },
    { x: x + r * 0.36, y: y + r * 0.37 },
    { x: x + r * 0.58, y: y + r * 0.14 },
  ], color, 1.4);
}

export function drawHandCardsIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xd5c394) {
  const r = size;
  const cards = [
    [
      { x: x - r * 1.1, y: y - r * 0.65 },
      { x: x - r * 0.28, y: y - r * 0.86 },
      { x: x - r * 0.03, y: y + r * 0.46 },
      { x: x - r * 0.9, y: y + r * 0.62 },
    ],
    [
      { x: x - r * 0.42, y: y - r * 0.92 },
      { x: x + r * 0.42, y: y - r * 0.92 },
      { x: x + r * 0.42, y: y + r * 0.64 },
      { x: x - r * 0.42, y: y + r * 0.64 },
    ],
    [
      { x: x + r * 0.28, y: y - r * 0.82 },
      { x: x + r * 1.08, y: y - r * 0.58 },
      { x: x + r * 0.87, y: y + r * 0.63 },
      { x: x + r * 0.08, y: y + r * 0.42 },
    ],
  ];
  cards.forEach((card, index) => trace(graphics, card, color, index === 1 ? 1.9 : 1.5, true, index === 1 ? 1 : 0.8));
}

export function drawPointerIcon(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xcfc4ad) {
  const r = size;
  const pointer = [
    { x: x - r * 0.55, y: y - r },
    { x: x + r * 0.66, y: y + r * 0.1 },
    { x: x + r * 0.12, y: y + r * 0.2 },
    { x: x + r * 0.52, y: y + r * 0.95 },
    { x: x + r * 0.22, y: y + r * 1.08 },
    { x: x - r * 0.18, y: y + r * 0.34 },
    { x: x - r * 0.52, y: y + r * 0.7 },
  ];
  graphics.fillStyle(color, 0.12);
  graphics.fillPoints(pointer, true);
  trace(graphics, pointer, color, 1.6, true);
}

export function drawEnemyBadge(graphics: Phaser.GameObjects.Graphics, x: number, y: number, size: number, color = 0xbd9ac0) {
  const r = size;
  const eyePoints = [
    { x: x - r, y: y - r * 0.1 },
    { x: x - r * 0.45, y: y - r * 0.72 },
    { x, y: y - r * 0.32 },
    { x: x + r * 0.45, y: y - r * 0.72 },
    { x: x + r, y: y - r * 0.1 },
    { x: x + r * 0.45, y: y + r * 0.58 },
    { x, y: y + r },
    { x: x - r * 0.45, y: y + r * 0.58 },
  ];
  graphics.fillStyle(color, 0.12);
  graphics.fillPoints(eyePoints, true);
  trace(graphics, eyePoints, color, 1.8, true);
  graphics.fillStyle(0xffdd84, 0.95);
  graphics.fillCircle(x - r * 0.33, y, r * 0.15);
  graphics.fillCircle(x + r * 0.33, y, r * 0.15);
}
