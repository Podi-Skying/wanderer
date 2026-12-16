import { describe, expect, it } from 'vitest';
import {
  beginEnemyTurn,
  COMBAT_RULES,
  createCombatState,
  playCard,
  resolveEnemyTurn,
  STARTER_DECK,
  type Card,
} from './combat';
import { ENCOUNTERS } from '../data/enemies';

const attack: Card = {
  id: 'test-fire-arrow', name: '火焰箭', kind: 'attack', cost: 2,
  effects: [{ type: 'damage', amount: 12 }], description: '造成 12 點傷害',
};
const shield: Card = {
  id: 'test-shield', name: '樹皮護盾', kind: 'defense', cost: 2,
  effects: [{ type: 'shield', amount: 15 }], description: '獲得 15 點護盾',
};
const focus: Card = {
  id: 'test-focus', name: '集中精神', kind: 'draw', cost: 1,
  effects: [{ type: 'draw', amount: 2 }], description: '抽取 2 張牌',
};

describe('turn-based card combat rules', () => {
  it('starts the first player turn with five cards and full energy', () => {
    const state = createCombatState();
    expect(STARTER_DECK).toHaveLength(20);
    expect(state.phase).toBe('player');
    expect(state.turnNumber).toBe(1);
    expect(state.hand).toHaveLength(COMBAT_RULES.startingHand);
    expect(state.hand.length + state.drawPile.length).toBe(20);
    expect(state.energy).toBe(COMBAT_RULES.startingEnergy);
    expect(state.playerHealth).toBe(100);
  });

  it('spends energy and applies attack damage exactly once', () => {
    const state = { ...createCombatState([attack]), hand: [attack], drawPile: [] };
    const next = playCard(state, attack.id);
    expect(next.enemyHealth).toBe(state.enemyHealth - 12);
    expect(next.energy).toBe(8);
    expect(next.hand).toHaveLength(0);
    expect(next.discardPile).toContain(attack);
    expect(playCard(next, attack.id)).toBe(next);
  });

  it('leaves a card untouched when energy is insufficient', () => {
    const state = { ...createCombatState([attack]), energy: 1, hand: [attack], drawPile: [] };
    const next = playCard(state, attack.id);
    expect(next.energy).toBe(1);
    expect(next.hand).toEqual([attack]);
    expect(next.discardPile).toHaveLength(0);
  });

  it('does not accept cards twice or allow card play during the enemy phase', () => {
    const state = { ...createCombatState([attack]), hand: [attack], drawPile: [] };
    const enemyPhase = beginEnemyTurn(state);
    expect(enemyPhase.phase).toBe('enemy');
    expect(playCard(enemyPhase, attack.id)).toBe(enemyPhase);
    expect(beginEnemyTurn(enemyPhase)).toBe(enemyPhase);
  });

  it('discards the remaining hand, consumes shield, then refills energy and draws five cards', () => {
    const deck = Array.from({ length: 12 }, (_, index) => ({ ...attack, id: `turn-card-${index}` }));
    const initial = {
      ...createCombatState(deck),
      energy: 2,
      shield: 15,
      hand: [deck[0], deck[1], deck[2]],
      drawPile: deck.slice(3),
      discardPile: [],
    };
    const enemyPhase = beginEnemyTurn(initial);
    expect(enemyPhase.hand).toHaveLength(0);
    expect(enemyPhase.discardPile).toEqual(initial.hand);
    const next = resolveEnemyTurn(enemyPhase);
    expect(next.phase).toBe('player');
    expect(next.turnNumber).toBe(2);
    expect(next.energy).toBe(next.maxEnergy);
    expect(next.hand).toHaveLength(COMBAT_RULES.cardsPerTurn);
    expect(next.shield).toBe(0);
    expect(next.playerHealth).toBe(100);
    expect(next.enemyAttackCount).toBe(1);
  });

  it('applies draw-card effects without exceeding the hand cap', () => {
    const deck = Array.from({ length: 12 }, (_, index) => ({ ...attack, id: `card-${index}` }));
    const initial = { ...createCombatState(deck), energy: 10, hand: [focus, ...deck.slice(0, 6)], drawPile: deck.slice(6) };
    expect(playCard(initial, focus.id).hand).toHaveLength(8);
    const full = { ...initial, hand: Array.from({ length: 8 }, (_, index) => ({ ...attack, id: `full-${index}` })) };
    expect(playCard(full, focus.id).hand).toHaveLength(8);
  });

  it('lets shield absorb the enemy attack and expires leftover shield after that action', () => {
    const state = { ...createCombatState([shield]), shield: 15, hand: [], drawPile: [] };
    const attacked = resolveEnemyTurn(beginEnemyTurn(state));
    expect(attacked.shield).toBe(0);
    expect(attacked.playerHealth).toBe(100);
    expect(attacked.enemyAttackCount).toBe(1);
  });

  it('cannot repeat an enemy action after the phase returns to the player', () => {
    const initial = createCombatState([]);
    const next = resolveEnemyTurn(beginEnemyTurn(initial));
    expect(next.playerHealth).toBe(90);
    expect(resolveEnemyTurn(next)).toBe(next);
    expect(next.playerHealth).toBe(90);
  });

  it('marks victory when an attack defeats the enemy and stops the turn flow', () => {
    const state = { ...createCombatState([attack]), enemyHealth: 12, hand: [attack], drawPile: [] };
    const next = playCard(state, attack.id);
    expect(next.result).toBe('victory');
    expect(beginEnemyTurn(next)).toBe(next);
  });

  it('marks defeat after the enemy acts and does not start another player turn', () => {
    const initial = { ...createCombatState([]), playerHealth: 10 };
    const defeated = resolveEnemyTurn(beginEnemyTurn(initial));
    expect(defeated.result).toBe('defeat');
    expect(defeated.phase).toBe('enemy');
    expect(defeated.playerHealth).toBe(0);
    expect(resolveEnemyTurn(defeated)).toBe(defeated);
  });

  it('makes the mist hound deal 16 damage on every third action', () => {
    const mistHound = ENCOUNTERS.find(({ id }) => id === 'mist-hound')!;
    let state = createCombatState([], 101, mistHound);
    state = resolveEnemyTurn(beginEnemyTurn(state));
    expect(state.playerHealth).toBe(92);
    state = resolveEnemyTurn(beginEnemyTurn(state));
    expect(state.playerHealth).toBe(84);
    state = resolveEnemyTurn(beginEnemyTurn(state));
    expect(state.playerHealth).toBe(68);
    expect(state.enemyAttackCount).toBe(3);
    expect(state.enemyAttackDamage).toBe(8);
  });

  it('telegraphs and resolves the ancient guardian special attack after enrage', () => {
    const strongAttack: Card = { ...attack, id: 'threshold-hit', effects: [{ type: 'damage', amount: 6 }] };
    const initial = {
      ...createCombatState([strongAttack], 101, ENCOUNTERS.find(({ id }) => id === 'ancient-guardian')!),
      enemyHealth: 95,
      hand: [strongAttack],
      drawPile: [],
    };
    const enraged = playCard(initial, strongAttack.id);
    expect(enraged.enemyIsEnraged).toBe(true);
    expect(enraged.enemyHealth).toBe(89);
    const afterFirst = resolveEnemyTurn(beginEnemyTurn(enraged));
    expect(afterFirst.enemyAttackKind).toBe('normal');
    const afterSecond = resolveEnemyTurn(beginEnemyTurn(afterFirst));
    expect(afterSecond.enemyAttackKind).toBe('special');
    expect(afterSecond.enemyAttackDamage).toBe(20);
    const afterSpecial = resolveEnemyTurn(beginEnemyTurn(afterSecond));
    expect(afterSpecial.enemyAttackCount).toBe(3);
    expect(afterSpecial.enemyAttackKind).toBe('normal');
    expect(afterSpecial.enemyAttackDamage).toBe(12);
    expect(afterSpecial.playerHealth).toBe(56);
  });
});
