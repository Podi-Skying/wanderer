import { ACTION_RULES } from '../data/actionTuning';

export { ACTION_RULES } from '../data/actionTuning';

export interface ActionCombatState {
  playerHealth: number;
  maxPlayerHealth: number;
  lanternEnergy: number;
  maxLanternEnergy: number;
  enemyHealth: number;
  maxEnemyHealth: number;
}

export function createActionCombatState(playerHealth: number, enemyHealth: number): ActionCombatState {
  const safeEnemyHealth = Math.max(0, enemyHealth);
  return {
    playerHealth: Math.max(0, Math.min(ACTION_RULES.maxPlayerHealth, playerHealth)),
    maxPlayerHealth: ACTION_RULES.maxPlayerHealth,
    lanternEnergy: ACTION_RULES.maxLanternEnergy,
    maxLanternEnergy: ACTION_RULES.maxLanternEnergy,
    enemyHealth: safeEnemyHealth,
    maxEnemyHealth: safeEnemyHealth,
  };
}

export function damageEnemy(state: ActionCombatState, amount: number): ActionCombatState {
  if (!Number.isFinite(amount) || amount <= 0 || state.enemyHealth <= 0) return state;
  return { ...state, enemyHealth: Math.max(0, state.enemyHealth - amount) };
}

export function damagePlayer(state: ActionCombatState, amount: number): ActionCombatState {
  if (!Number.isFinite(amount) || amount <= 0 || state.playerHealth <= 0) return state;
  return { ...state, playerHealth: Math.max(0, state.playerHealth - amount) };
}

export function trySpendLantern(state: ActionCombatState, amount: number) {
  if (!Number.isFinite(amount) || amount <= 0 || state.lanternEnergy < amount) {
    return { state, spent: false };
  }
  return { state: { ...state, lanternEnergy: state.lanternEnergy - amount }, spent: true };
}

export function regenerateLantern(state: ActionCombatState, deltaMs: number): ActionCombatState {
  if (!Number.isFinite(deltaMs) || deltaMs <= 0) return state;
  const amount = (ACTION_RULES.lanternRegenPerSecond * Math.min(deltaMs, 100)) / 1_000;
  return { ...state, lanternEnergy: Math.min(state.maxLanternEnergy, state.lanternEnergy + amount) };
}

export function drainLantern(state: ActionCombatState, deltaMs: number): ActionCombatState {
  if (!Number.isFinite(deltaMs) || deltaMs <= 0) return state;
  const amount = (ACTION_RULES.lanternHoldDrainPerSecond * Math.min(deltaMs, 100)) / 1_000;
  return { ...state, lanternEnergy: Math.max(0, state.lanternEnergy - amount) };
}

export function refillLantern(state: ActionCombatState): ActionCombatState {
  return state.lanternEnergy === state.maxLanternEnergy
    ? state
    : { ...state, lanternEnergy: state.maxLanternEnergy };
}

export function restoreLanternEnergy(state: ActionCombatState, amount: number): ActionCombatState {
  if (!Number.isFinite(amount) || amount <= 0) return state;
  return { ...state, lanternEnergy: Math.min(state.maxLanternEnergy, state.lanternEnergy + amount) };
}

export function lanternLightRadius(energy: number, raised = false) {
  const ratio = Math.min(1, Math.max(0, energy / ACTION_RULES.maxLanternEnergy));
  const radius = ACTION_RULES.lanternEmptyRadius
    + (ACTION_RULES.lanternFullRadius - ACTION_RULES.lanternEmptyRadius) * ratio;
  return raised && ratio > 0 ? radius * ACTION_RULES.lanternRaisedRadiusMultiplier : radius;
}
