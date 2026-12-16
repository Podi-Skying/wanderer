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
export type CombatPhase = 'player' | 'enemy';

export interface CombatState {
  phase: CombatPhase;
  turnNumber: number;
  playerHealth: number;
  maxPlayerHealth: number;
  shield: number;
  energy: number;
  maxEnergy: number;
  enemyHealth: number;
  maxEnemyHealth: number;
  enemyAttackDamage: number;
  enemyAttackCount: number;
  enemyId: string;
  enemyName: string;
  enemyAttackName: string;
  enemyAttackKind: 'normal' | 'special';
  enemyIsEnraged: boolean;
  enemyNormalAttacksSinceSpecial: number;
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
  cardsPerTurn: 5,
  maxHand: 8,
  startingEnergy: 10,
  maxEnergy: 10,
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
    phase: 'player',
    turnNumber: 1,
    playerHealth: Math.max(0, Math.min(100, startingHealth)),
    maxPlayerHealth: 100,
    shield: 0,
    energy: COMBAT_RULES.startingEnergy,
    maxEnergy: COMBAT_RULES.maxEnergy,
    enemyHealth: enemy.maxHealth,
    maxEnemyHealth: enemy.maxHealth,
    enemyAttackDamage: enemy.attackDamage,
    enemyAttackCount: 0,
    enemyId: enemy.id,
    enemyName: enemy.name,
    enemyAttackName: enemy.attackName,
    enemyAttackKind: 'normal',
    enemyIsEnraged: false,
    enemyNormalAttacksSinceSpecial: 0,
    hand: [],
    drawPile: shuffled.cards,
    discardPile: [],
    randomSeed: shuffled.seed,
    result: 'playing',
    lastMessage: `${enemy.name}正在準備${enemy.attackName}。`,
  };
  return drawCards(state, COMBAT_RULES.startingHand);
}

export function playCard(state: CombatState, cardId: string): CombatState {
  if (state.result !== 'playing' || state.phase !== 'player') return state;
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

function intendedAttackDamage(enemy: EnemyDefinition, attackNumber: number, kind: CombatState['enemyAttackKind']) {
  if (kind === 'special') return enemy.specialDamage ?? enemy.attackDamage;
  if (enemy.id === 'mist-hound' && attackNumber % 3 === 0) return 16;
  return enemy.attackDamage;
}

/** Close the player's hand and lock card play while the enemy animation runs. */
export function beginEnemyTurn(state: CombatState): CombatState {
  if (state.result !== 'playing' || state.phase !== 'player') return state;
  return {
    ...state,
    phase: 'enemy',
    hand: [],
    discardPile: [...state.discardPile, ...state.hand],
    lastMessage: `${state.enemyName}開始行動。`,
  };
}

/** Resolve exactly one enemy action, then refill energy and draw for the next player turn. */
export function resolveEnemyTurn(state: CombatState): CombatState {
  if (state.result !== 'playing' || state.phase !== 'enemy') return state;
  const enemy = ENCOUNTERS.find((item) => item.id === state.enemyId);
  if (!enemy) return state;

  const attackNumber = state.enemyAttackCount + 1;
  const attackDamage = intendedAttackDamage(enemy, attackNumber, state.enemyAttackKind);
  const absorbed = Math.min(state.shield, attackDamage);
  const damage = attackDamage - absorbed;
  const playerHealth = Math.max(0, state.playerHealth - damage);
  const result = resolveResult(playerHealth, state.enemyHealth);
  const usedSpecial = state.enemyAttackKind === 'special';
  let enemyNormalAttacksSinceSpecial = usedSpecial ? 0 : state.enemyNormalAttacksSinceSpecial + 1;
  let enemyAttackKind: CombatState['enemyAttackKind'] = 'normal';

  if (
    !usedSpecial
    && state.enemyIsEnraged
    && enemy.specialDamage
    && enemyNormalAttacksSinceSpecial >= (enemy.normalAttacksBeforeSpecial ?? 1)
  ) {
    enemyAttackKind = 'special';
    enemyNormalAttacksSinceSpecial = 0;
  }

  const nextState: CombatState = {
    ...state,
    phase: result === 'playing' ? 'player' : 'enemy',
    turnNumber: result === 'playing' ? state.turnNumber + 1 : state.turnNumber,
    energy: result === 'playing' ? state.maxEnergy : 0,
    shield: 0,
    playerHealth,
    enemyAttackCount: attackNumber,
    enemyAttackKind,
    enemyAttackDamage: intendedAttackDamage(enemy, attackNumber + 1, enemyAttackKind),
    enemyNormalAttacksSinceSpecial,
    result,
    hand: [],
    lastMessage: result === 'defeat'
      ? '提燈的火光熄滅了。'
      : absorbed > 0
        ? `${state.enemyName}使出${usedSpecial ? '蓄力攻擊' : state.enemyAttackName}；護盾吸收 ${absorbed} 點，生命受到 ${damage} 點傷害。`
        : `${state.enemyName}使出${usedSpecial ? '蓄力攻擊' : state.enemyAttackName}，造成 ${damage} 點傷害。`,
  };

  if (result === 'defeat') return nextState;
  return {
    ...drawCards(nextState, COMBAT_RULES.cardsPerTurn),
    lastMessage: `${nextState.lastMessage}　第 ${nextState.turnNumber} 回合開始。`,
  };
}
