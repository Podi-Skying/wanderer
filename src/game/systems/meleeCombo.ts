import { COMBAT_FEEL } from '../data/actionTuning';

/**
 * 提燈斬三段連擊的狀態機（純邏輯，不碰 Phaser）。
 * 一段 = 出手前 windup → 判定 active → 收招 recovery。
 * 收招最後 comboChainWindowMs 內按下攻擊，會在收招結束時接下一段；
 * 太早按會被記住（預按），太晚按就從第一段重新開始。
 */
export type ComboPhase = 'idle' | 'windup' | 'active' | 'recovery';

export interface ComboState {
  phase: ComboPhase;
  /** 目前這一段是第幾段，1 至 3；idle 時為 0 */
  step: number;
  phaseEndsAt: number;
  queued: boolean;
  /** 這一段的判定是否已經打到東西（每段只結算一次） */
  hitResolved: boolean;
}

export interface ComboEvent {
  type: 'swing' | 'hitWindow' | 'end';
  step: number;
}

export function createComboState(): ComboState {
  return { phase: 'idle', step: 0, phaseEndsAt: 0, queued: false, hitResolved: false };
}

export function comboDamageFor(step: number) {
  const index = Math.min(Math.max(step, 1), COMBAT_FEEL.comboDamage.length) - 1;
  return COMBAT_FEEL.comboDamage[index];
}

export function isFinisher(step: number) {
  return step >= COMBAT_FEEL.comboDamage.length;
}

function startStep(step: number, now: number): ComboState {
  return { phase: 'windup', step, phaseEndsAt: now + COMBAT_FEEL.comboWindupMs, queued: false, hitResolved: false };
}

/** 玩家按下攻擊鍵 */
export function pressAttack(state: ComboState, now: number): { state: ComboState; events: ComboEvent[] } {
  if (state.phase === 'idle') {
    return { state: startStep(1, now), events: [{ type: 'swing', step: 1 }] };
  }
  if (state.phase === 'recovery') {
    const chainOpensAt = state.phaseEndsAt - COMBAT_FEEL.comboChainWindowMs;
    if (now >= chainOpensAt && state.step < COMBAT_FEEL.comboDamage.length) {
      return { state: { ...state, queued: true }, events: [] };
    }
    return { state, events: [] };
  }
  // windup / active 時按下：記住，等收招時再判斷能不能接
  if (state.step < COMBAT_FEEL.comboDamage.length) return { state: { ...state, queued: true }, events: [] };
  return { state, events: [] };
}

/** 每一幀推進 */
export function advanceCombo(state: ComboState, now: number): { state: ComboState; events: ComboEvent[] } {
  const events: ComboEvent[] = [];
  let next = state;
  // 一幀可能跨過多個階段（例如卡頓），用迴圈補齊
  for (let guard = 0; guard < 6 && next.phase !== 'idle' && now >= next.phaseEndsAt; guard += 1) {
    if (next.phase === 'windup') {
      next = { ...next, phase: 'active', phaseEndsAt: next.phaseEndsAt + COMBAT_FEEL.comboActiveMs };
      events.push({ type: 'hitWindow', step: next.step });
    } else if (next.phase === 'active') {
      next = { ...next, phase: 'recovery', phaseEndsAt: next.phaseEndsAt + COMBAT_FEEL.comboRecoveryMs };
    } else {
      const canChain = next.queued && next.step < COMBAT_FEEL.comboDamage.length;
      if (canChain) {
        const step = next.step + 1;
        next = startStep(step, next.phaseEndsAt);
        events.push({ type: 'swing', step });
      } else {
        events.push({ type: 'end', step: next.step });
        next = createComboState();
      }
    }
  }
  return { state: next, events };
}

/** 判定期間第一次打中時呼叫，避免同一段重複結算 */
export function markHitResolved(state: ComboState): ComboState {
  return state.hitResolved ? state : { ...state, hitResolved: true };
}

/** 被打斷（受傷、閃避）時重置 */
export function cancelCombo(): ComboState {
  return createComboState();
}
