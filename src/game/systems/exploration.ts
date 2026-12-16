export type ExplorerFacing = 'front' | 'left' | 'right' | 'back';

export interface ExplorerPoint {
  x: number;
  y: number;
}

export interface MovementInput {
  x: number;
  y: number;
}

export const FOREST_GATE: ExplorerPoint = { x: 710, y: 320 };
export const EXPLORER_SPEED = 220;

const MIN_Y = 298;
const MAX_Y = 652;

function clamp(value: number, min: number, max: number) {
  return Math.max(min, Math.min(max, value));
}

function trailBounds(y: number) {
  const progress = clamp((y - MIN_Y) / (MAX_Y - MIN_Y), 0, 1);
  const centerX = FOREST_GATE.x - progress * 45;
  const halfWidth = 100 + progress * 260;
  return { minX: centerX - halfWidth, maxX: centerX + halfWidth };
}

/** Move inside the painted forest path; diagonal movement has the same speed as cardinal movement. */
export function moveExplorer(
  position: ExplorerPoint,
  input: MovementInput,
  deltaMs: number,
  speed = EXPLORER_SPEED,
): ExplorerPoint {
  const magnitude = Math.hypot(input.x, input.y);
  const scale = magnitude > 1 ? 1 / magnitude : 1;
  const delta = Math.max(0, Math.min(deltaMs, 50)) / 1_000;
  const y = clamp(position.y + input.y * scale * speed * delta, MIN_Y, MAX_Y);
  const bounds = trailBounds(y);
  return {
    x: clamp(position.x + input.x * scale * speed * delta, bounds.minX, bounds.maxX),
    y,
  };
}

export function facingFromInput(input: MovementInput): ExplorerFacing | null {
  if (input.x === 0 && input.y === 0) return null;
  if (Math.abs(input.x) > Math.abs(input.y)) return input.x < 0 ? 'left' : 'right';
  return input.y < 0 ? 'back' : 'front';
}

export function explorerScaleAt(y: number) {
  const progress = clamp((y - MIN_Y) / (MAX_Y - MIN_Y), 0, 1);
  return 0.58 + progress * 0.48;
}

export function isNearForestGate(position: ExplorerPoint, radius = 72) {
  return Math.hypot(position.x - FOREST_GATE.x, position.y - FOREST_GATE.y) <= radius;
}
