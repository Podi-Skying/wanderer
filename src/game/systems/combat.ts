import { ENCOUNTERS } from '../data/enemies';
import type { EnemyDefinition } from '../data/enemies';

export type CardKind = 'attack' | 'defense' | 'draw' | 'heal';

export type CardEffect =
  | { type: 'damage'; amount: number }
  | { type: 'shield'; amount: number }
  | { type: 'draw'; amount: number }
  | { type: 'heal'; amount: number };

export interface Card {
  id: string;
  name: string;
  kind: CardKind;
  cost: number;
  effects: CardEffect[];
  description: string;
  upgradeLevel?: number;
}

export type CombatResult = 'playing' | 'victory' | 'defeat';

export interface CombatState {
  playerHealth: number;
  maxPlayerHealth: number;
  shield: number;
  energy: number;
  maxEnergy: number;
  energyElapsedMs: number;
  enemyHealth: number;
  maxEnemyHealth: number;
  enemyAttackDamage: number;
  enemyAttackIntervalMs: number;
  enemyAttackCountdownMs: number;
  enemyAttackCount: number;
  enemyId: string;
  enemyName: string;
  enemyAttackName: string;
  enemyAttackKind: 'normal' | 'special';
  enemyIsEnraged: boolean;
  enemyNormalAttacksSinceSpecial: number;
  autoDrawElapsedMs: number;
  hand: Card[];
  drawPile: Card[];
  discardPile: Card[];
  randomSeed: number;
  result: CombatResult;
  lastMessage: string;
}

const STARTER_DECK_DATA: Omit<Card, 'id'>[] = [
  ...Array.from({ length: 6 }, () => ({
    name: '火焰箭', kind: 'attack' as const, cost: 2,
    effects: [{ type: 'damage' as const, amount: 12 }], description: '造成 12 點傷害',
  })),
  ...Array.from({ length: 5 }, () => ({
    name: '樹皮護盾', kind: 'defense' as const, cost: 2,
    effects: [{ type: 'shield' as const, amount: 15 }], description: '獲得 15 點護盾',
  })),
  ...Array.from({ length: 4 }, () => ({
    name: '集中精神', kind: 'draw' as const, cost: 1,
    effects: [{ type: 'draw' as const, amount: 2 }], description: '抽取 2 張牌',
  })),
  ...Array.from({ length: 2 }, () => ({
    name: '星燼爆發', kind: 'attack' as const, cost: 4,
    effects: [{ type: 'damage' as const, amount: 32 }], description: '造成 32 點傷害',
  })),
  ...Array.from({ length: 3 }, () => ({
    name: '星光治癒', kind: 'heal' as const, cost: 3,
    effects: [{ type: 'heal' as const, amount: 12 }], description: '恢復 12 點生命',
  })),
];

export const STARTER_DECK: Card[] = STARTER_DECK_DATA.map((card, index) => ({
  ...card,
  id: `${card.name}-${String(index + 1).padStart(2, '0')}`,
}));

export const COMBAT_RULES = {
  startingHand: 5,
  maxHand: 8,
  autoDrawIntervalMs: 4_000,
  energyRegenerationIntervalMs: 1_000,
  enemyHealth: 60,
  enemyAttackDamage: 10,
  enemyAttackIntervalMs: 5_000,
  fixedStepMs: 50,
} as const;

function shuffle(cards: Card[], seed: number): { cards: Card[]; seed: number } {
  const shuffled = [...cards];
  let nextSeed = seed >>> 0;
  for (let index = shuffled.length - 1; index > 0; index -= 1) {
    nextSeed = (nextSeed * 1_664_525 + 1_013_904_223) >>> 0;
    const swapIndex = nextSeed % (index + 1);
    [shuffled[index], shuffled[swapIndex]] = [shuffled[swapIndex], shuffled[index]];
  }
  return { cards: shuffled, seed: nextSeed };
}

function drawOne(state: CombatState): CombatState {
  if (state.hand.length >= COMBAT_RULES.maxHand) return state;
  let { drawPile, discardPile, randomSeed } = state;
  if (drawPile.length === 0 && discardPile.length > 0) {
    const shuffled = shuffle(discardPile, randomSeed);
    drawPile = shuffled.cards;
    discardPile = [];
    randomSeed = shuffled.seed;
  }
  const card = drawPile.at(-1);
  if (!card) return { ...state, drawPile, discardPile, randomSeed };
  return {
    ...state,
    hand: [...state.hand, card],
    drawPile: drawPile.slice(0, -1),
    discardPile,
    randomSeed,
  };
}

function drawCards(state: CombatState, count: number): CombatState {
  let next = state;
  for (let index = 0; index < count; index += 1) next = drawOne(next);
  return next;
}

function resolveResult(playerHealth: number, enemyHealth: number): CombatResult {
  if (playerHealth <= 0) return 'defeat';
  if (enemyHealth <= 0) return 'victory';
  return 'playing';
}

export function createCombatState(
  deck: Card[] = STARTER_DECK,
  seed = 101,
  enemy: EnemyDefinition = ENCOUNTERS[0],
  startingHealth = 100,
): CombatState {
  const shuffled = shuffle(deck, seed);
  const state: CombatState = {
    playerHealth: Math.max(0, Math.min(100, startingHealth)),
    maxPlayerHealth: 100,
    shield: 0,
    energy: 3,
    maxEnergy: 10,
    energyElapsedMs: 0,
    enemyHealth: enemy.maxHealth,
    maxEnemyHealth: enemy.maxHealth,
    enemyAttackDamage: enemy.attackDamage,
    enemyAttackIntervalMs: enemy.attackIntervalMs,
    enemyAttackCountdownMs: enemy.attackIntervalMs,
    enemyAttackCount: 0,
    enemyId: enemy.id,
    enemyName: enemy.name,
    enemyAttackName: enemy.attackName,
    enemyAttackKind: 'normal',
    enemyIsEnraged: false,
    enemyNormalAttacksSinceSpecial: 0,
    autoDrawElapsedMs: 0,
    hand: [],
    drawPile: shuffled.cards,
    discardPile: [],
    randomSeed: shuffled.seed,
    result: 'playing',
    lastMessage: `${enemy.name}盯著提燈。${enemy.attackName}將在 ${(enemy.attackIntervalMs / 1_000).toFixed(0)} 秒後抵達。`,
  };
  return drawCards(state, COMBAT_RULES.startingHand);
}

export function playCard(state: CombatState, cardId: string): CombatState {
  if (state.result !== 'playing') return state;
  const index = state.hand.findIndex((card) => card.id === cardId);
  if (index < 0) return state;
  const card = state.hand[index];
  if (card.cost > state.energy) {
    return { ...state, lastMessage: '星火不足；這張牌暫時無法使用。' };
  }

  const hand = [...state.hand];
  hand.splice(index, 1);
  let next: CombatState = {
    ...state,
    hand,
    discardPile: [...state.discardPile, card],
    energy: state.energy - card.cost,
    lastMessage: `${card.name}：${card.description}。`,
  };

  for (const effect of card.effects) {
    if (effect.type === 'damage') {
      next = { ...next, enemyHealth: Math.max(0, next.enemyHealth - effect.amount) };
    } else if (effect.type === 'shield') {
      next = { ...next, shield: next.shield + effect.amount };
    } else if (effect.type === 'heal') {
      next = { ...next, playerHealth: Math.min(next.maxPlayerHealth, next.playerHealth + effect.amount) };
    } else {
      next = drawCards(next, effect.amount);
    }
  }

  const enemy = ENCOUNTERS.find((item) => item.id === next.enemyId);
  if (enemy?.enrageAtHealth && !next.enemyIsEnraged && next.enemyHealth > 0 && next.enemyHealth <= enemy.enrageAtHealth) {
    next = {
      ...next,
      enemyIsEnraged: true,
      enemyAttackIntervalMs: enemy.enragedAttackIntervalMs ?? enemy.attackIntervalMs,
      enemyAttackCountdownMs: enemy.enragedAttackIntervalMs ?? enemy.attackIntervalMs,
      enemyAttackKind: 'normal',
      enemyNormalAttacksSinceSpecial: 0,
      lastMessage: `${enemy.name}的生命低於一半，樹根燃起星火！`,
    };
  }

  const result = resolveResult(next.playerHealth, next.enemyHealth);
  return {
    ...next,
    result,
    lastMessage: result === 'victory'
      ? '森林哥布林倒下了，路徑重新顯露。'
      : next.lastMessage,
  };
}

function advanceFixedStep(state: CombatState, milliseconds: number): CombatState {
  let next: CombatState = {
    ...state,
    energyElapsedMs: state.energyElapsedMs + milliseconds,
    autoDrawElapsedMs: state.autoDrawElapsedMs + milliseconds,
    enemyAttackCountdownMs: state.enemyAttackCountdownMs - milliseconds,
  };

  while (next.energyElapsedMs >= COMBAT_RULES.energyRegenerationIntervalMs) {
    next = {
      ...next,
      energy: Math.min(next.maxEnergy, next.energy + 1),
      energyElapsedMs: next.energy >= next.maxEnergy
        ? Math.min(next.energyElapsedMs, COMBAT_RULES.energyRegenerationIntervalMs - 1)
        : next.energyElapsedMs - COMBAT_RULES.energyRegenerationIntervalMs,
    };
  }

  while (next.autoDrawElapsedMs >= COMBAT_RULES.autoDrawIntervalMs) {
    next = { ...drawOne(next), autoDrawElapsedMs: next.autoDrawElapsedMs - COMBAT_RULES.autoDrawIntervalMs };
  }

  if (next.enemyAttackCountdownMs <= 0) {
    const absorbed = Math.min(next.shield, next.enemyAttackDamage);
    const damage = next.enemyAttackDamage - absorbed;
    const shield = next.shield - absorbed;
    const playerHealth = Math.max(0, next.playerHealth - damage);
    const result = resolveResult(playerHealth, next.enemyHealth);
    const enemy = ENCOUNTERS.find((item) => item.id === next.enemyId);
    let enemyAttackKind: CombatState['enemyAttackKind'] = 'normal';
    let enemyNormalAttacksSinceSpecial = next.enemyNormalAttacksSinceSpecial;
    let countdown = next.enemyAttackIntervalMs;
    if (next.enemyAttackKind === 'special') {
      enemyNormalAttacksSinceSpecial = 0;
    } else {
      enemyNormalAttacksSinceSpecial += 1;
      if (
        next.enemyIsEnraged
        && enemy?.specialDamage
        && enemy.specialChargeMs
        && enemyNormalAttacksSinceSpecial >= (enemy.normalAttacksBeforeSpecial ?? 1)
      ) {
        enemyAttackKind = 'special';
        enemyNormalAttacksSinceSpecial = 0;
        countdown = enemy.specialChargeMs;
      }
    }
    const nextAttackCount = next.enemyAttackCount + 1;
    const enemyAttackDamage = enemyAttackKind === 'special'
      ? (enemy?.specialDamage ?? next.enemyAttackDamage)
      : enemy?.id === 'mist-hound' && (nextAttackCount + 1) % 3 === 0
        ? 16
        : enemy?.attackDamage ?? next.enemyAttackDamage;
    next = {
      ...next,
      shield,
      playerHealth,
      enemyAttackCount: nextAttackCount,
      enemyAttackKind,
      enemyAttackDamage,
      enemyAttackCountdownMs: countdown,
      enemyNormalAttacksSinceSpecial,
      result,
      lastMessage: result === 'defeat'
        ? '提燈的火光熄滅了。'
        : absorbed > 0
          ? `${next.enemyName}使出${next.enemyAttackName}；護盾吸收 ${absorbed} 點，生命受到 ${damage} 點傷害。`
          : `${next.enemyName}使出${next.enemyAttackName}，造成 ${damage} 點傷害。`,
    };
  }

  return next;
}

/** Advance simulation time in fixed steps. Call only while the battle is in the foreground. */
export function tickCombat(state: CombatState, deltaMs: number): CombatState {
  if (state.result !== 'playing' || deltaMs <= 0) return state;
  let next = state;
  let remaining = deltaMs;
  while (remaining > 0 && next.result === 'playing') {
    const step = Math.min(remaining, COMBAT_RULES.fixedStepMs);
    next = advanceFixedStep(next, step);
    remaining -= step;
  }
  return next;
}
