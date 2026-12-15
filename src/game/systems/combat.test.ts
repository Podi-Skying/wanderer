import { describe, expect, it } from 'vitest';
import {
  COMBAT_RULES,
  createCombatState,
  playCard,
  STARTER_DECK,
  tickCombat,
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

describe('real-time card combat rules', () => {
  it('builds the specified 20-card starter deck and opens with five cards', () => {
    const state = createCombatState();
    expect(STARTER_DECK).toHaveLength(20);
    expect(state.hand).toHaveLength(5);
    expect(state.hand.length + state.drawPile.length).toBe(20);
    expect(state.energy).toBe(3);
    expect(state.playerHealth).toBe(100);
  });

  it('spends energy and applies attack damage exactly once', () => {
    const state = { ...createCombatState([attack]), hand: [attack], drawPile: [] };
    const next = playCard(state, attack.id);
    expect(next.enemyHealth).toBe(state.enemyHealth - 12);
    expect(next.energy).toBe(1);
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

  it('regenerates one energy per second and respects the cap', () => {
    const initial = { ...createCombatState([]), energy: 3 };
    expect(tickCombat(initial, 999).energy).toBe(3);
    expect(tickCombat(initial, 1_000).energy).toBe(4);
    const capped = { ...initial, energy: 10 };
    expect(tickCombat(capped, 8_000).energy).toBe(10);
  });

  it('automatically draws one card every four seconds up to the hand cap', () => {
    const deck = Array.from({ length: 10 }, (_, index) => ({ ...attack, id: `card-${index}` }));
    const initial = { ...createCombatState(deck), hand: [deck[0]], drawPile: deck.slice(1) };
    expect(tickCombat(initial, COMBAT_RULES.autoDrawIntervalMs - 1).hand).toHaveLength(1);
    expect(tickCombat(initial, COMBAT_RULES.autoDrawIntervalMs).hand).toHaveLength(2);
    const full = { ...initial, hand: deck.slice(0, 8), drawPile: deck.slice(8) };
    expect(tickCombat(full, COMBAT_RULES.autoDrawIntervalMs).hand).toHaveLength(8);
  });

  it('uses a focus card to draw two without exceeding eight cards', () => {
    const deck = Array.from({ length: 12 }, (_, index) => ({ ...attack, id: `card-${index}` }));
    const initial = { ...createCombatState(deck), energy: 3, hand: [focus, deck[0], deck[1], deck[2], deck[3]], drawPile: deck.slice(4) };
    expect(playCard(initial, focus.id).hand).toHaveLength(6);
    const almostFull = { ...initial, hand: [focus, ...deck.slice(0, 6)], drawPile: deck.slice(6) };
    expect(playCard(almostFull, focus.id).hand).toHaveLength(8);
  });

  it('lets shield absorb an enemy attack before health is reduced', () => {
    const state = { ...createCombatState([shield]), energy: 2, hand: [shield], drawPile: [] };
    const guarded = playCard(state, shield.id);
    const attacked = tickCombat(guarded, COMBAT_RULES.enemyAttackIntervalMs);
    expect(attacked.shield).toBe(5);
    expect(attacked.playerHealth).toBe(100);
    expect(attacked.enemyAttackCount).toBe(1);
  });

  it('shows enemy intent, attacks every five seconds, and stops after defeat', () => {
    const initial = { ...createCombatState([]), playerHealth: 10 };
    const warned = tickCombat(initial, COMBAT_RULES.enemyAttackIntervalMs - 100);
    expect(warned.enemyAttackCountdownMs).toBe(100);
    const defeated = tickCombat(warned, 100);
    expect(defeated.result).toBe('defeat');
    expect(defeated.playerHealth).toBe(0);
    expect(tickCombat(defeated, 30_000)).toBe(defeated);
  });

  it('marks victory when an attack defeats the enemy and stops the simulation', () => {
    const state = { ...createCombatState([attack]), enemyHealth: 12, hand: [attack], drawPile: [] };
    const next = playCard(state, attack.id);
    expect(next.result).toBe('victory');
    expect(tickCombat(next, 30_000)).toBe(next);
  });

  it('makes the mist hound deal 16 damage on every third strike', () => {
    const initial = createCombatState([], 101, ENCOUNTERS[2]);
    const afterTwo = tickCombat(initial, 8_000);
    expect(afterTwo.enemyAttackCount).toBe(2);
    expect(afterTwo.enemyAttackDamage).toBe(16);
    const afterThree = tickCombat(afterTwo, 4_000);
    expect(afterThree.enemyAttackCount).toBe(3);
    expect(afterThree.playerHealth).toBe(100 - 8 - 8 - 16);
    expect(afterThree.enemyAttackDamage).toBe(8);
  });

  it('enrages the ancient guardian below half health and telegraphs its charged attack', () => {
    const strongAttack: Card = {
      ...attack, id: 'threshold-hit', effects: [{ type: 'damage', amount: 6 }],
    };
    const initial = {
      ...createCombatState([strongAttack], 101, ENCOUNTERS[4]),
      enemyHealth: 95,
      hand: [strongAttack],
      drawPile: [],
    };
    const enraged = playCard(initial, strongAttack.id);
    expect(enraged.enemyIsEnraged).toBe(true);
    expect(enraged.enemyHealth).toBe(89);
    expect(enraged.enemyAttackCountdownMs).toBe(4_000);

    const afterTwoNormalHits = tickCombat(enraged, 8_000);
    expect(afterTwoNormalHits.enemyAttackCount).toBe(2);
    expect(afterTwoNormalHits.enemyAttackKind).toBe('special');
    expect(afterTwoNormalHits.enemyAttackDamage).toBe(20);
    expect(afterTwoNormalHits.enemyAttackCountdownMs).toBe(2_000);

    const afterSpecial = tickCombat(afterTwoNormalHits, 2_000);
    expect(afterSpecial.enemyAttackCount).toBe(3);
    expect(afterSpecial.enemyAttackKind).toBe('normal');
    expect(afterSpecial.enemyAttackDamage).toBe(12);
    expect(afterSpecial.playerHealth).toBe(100 - 12 - 12 - 20);
  });
});
