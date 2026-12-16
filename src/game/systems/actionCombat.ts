export interface ActionCombatState {
  playerHealth: number;
  maxPlayerHealth: number;
  lanternEnergy: number;
  maxLanternEnergy: number;
  enemyHealth: number;
  maxEnemyHealth: number;
}

export const ACTION_RULES = {
  maxPlayerHealth: 100,
  maxLanternEnergy: 100,
  meleeDamage: 18,
  spellDamage: 24,
  spellCost: 30,
  lanternRegenPerSecond: 8,
  fallDamage: 18,
  enemyContactDamage: 12,
  invulnerabilityMs: 850,
} as const;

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
