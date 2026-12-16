import { describe, expect, it } from 'vitest';
import { COMBAT_FEEL } from '../data/actionTuning';
import { advanceCombo, comboDamageFor, createComboState, isFinisher, pressAttack } from './meleeCombo';

const { comboWindupMs: W, comboActiveMs: A, comboRecoveryMs: R } = COMBAT_FEEL;

describe('lantern slash three-step combo', () => {
  it('deals 10 / 10 / 16 and marks the third step as the finisher', () => {
    expect([1, 2, 3].map(comboDamageFor)).toEqual([10, 10, 16]);
    expect(isFinisher(2)).toBe(false);
    expect(isFinisher(3)).toBe(true);
  });

  it('opens the hit window after the 70 ms windup and ends after recovery', () => {
    let { state, events } = pressAttack(createComboState(), 0);
    expect(events).toEqual([{ type: 'swing', step: 1 }]);
    ({ state, events } = advanceCombo(state, W - 1));
    expect(events).toEqual([]);
    ({ state, events } = advanceCombo(state, W));
    expect(events).toEqual([{ type: 'hitWindow', step: 1 }]);
    expect(state.phase).toBe('active');
    ({ state, events } = advanceCombo(state, W + A + R));
    expect(events).toEqual([{ type: 'end', step: 1 }]);
    expect(state.phase).toBe('idle');
  });

  it('chains to the next step only when pressed in the last 100 ms of recovery', () => {
    let { state } = pressAttack(createComboState(), 0);
    ({ state } = advanceCombo(state, W + A + 10));
    expect(state.phase).toBe('recovery');
    // 太早（收招剛開始）按下不算
    ({ state } = pressAttack(state, W + A + 10));
    expect(state.queued).toBe(false);
    const inWindow = W + A + R - COMBAT_FEEL.comboChainWindowMs + 5;
    ({ state } = pressAttack(state, inWindow));
    expect(state.queued).toBe(true);
    const result = advanceCombo(state, W + A + R);
    expect(result.events).toEqual([{ type: 'swing', step: 2 }]);
    expect(result.state.step).toBe(2);
  });

  it('remembers a press made during the swing and never goes past step 3', () => {
    let t = 0;
    let { state } = pressAttack(createComboState(), t);
    for (let step = 1; step <= 3; step += 1) {
      ({ state } = pressAttack(state, t + 5));
      t += W + A + R;
      const result = advanceCombo(state, t);
      state = result.state;
    }
    expect(state.phase).toBe('idle');
    expect(state.step).toBe(0);
  });

  it('catches up through several phases after a long frame', () => {
    const { state } = pressAttack(createComboState(), 0);
    const result = advanceCombo(state, 2_000);
    expect(result.events.map((event) => event.type)).toEqual(['hitWindow', 'end']);
    expect(result.state.phase).toBe('idle');
  });
});
