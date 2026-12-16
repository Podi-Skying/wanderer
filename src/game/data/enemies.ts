export interface EnemyDefinition {
  id: string;
  name: string;
  areaName: string;
  maxHealth: number;
  attackDamage: number;
  attackIntervalMs: number;
  spriteTexture: string;
  attackName: string;
  enrageAtHealth?: number;
  enragedAttackIntervalMs?: number;
  specialDamage?: number;
  specialChargeMs?: number;
  normalAttacksBeforeSpecial?: number;
}

export const ENCOUNTERS: EnemyDefinition[] = [
  {
    id: 'forest-goblin', name: '森林哥布林', areaName: '霧林邊境', maxHealth: 60, attackDamage: 10,
    attackIntervalMs: 5_000, spriteTexture: 'forest-goblin-model', attackName: '木杖重擊',
  },
  {
    id: 'ash-thief', name: '灰燼竊賊', areaName: '灰燼古徑', maxHealth: 70, attackDamage: 9,
    attackIntervalMs: 5_000, spriteTexture: 'forest-goblin-model', attackName: '灰燼飛刃',
  },
  {
    id: 'mist-hound', name: '霧影獵犬', areaName: '月影深谷', maxHealth: 90, attackDamage: 8,
    attackIntervalMs: 4_000, spriteTexture: 'mist-hound-model', attackName: '霧爪撲擊',
  },
  {
    id: 'night-goblin', name: '長夜哥布林', areaName: '長夜遺跡', maxHealth: 110, attackDamage: 11,
    attackIntervalMs: 4_500, spriteTexture: 'forest-goblin-model', attackName: '長夜重擊',
  },
  {
    id: 'ancient-guardian', name: '古樹守望者', areaName: '古樹聖所', maxHealth: 180, attackDamage: 12,
    attackIntervalMs: 5_000, spriteTexture: 'ancient-guardian-model', attackName: '根枝橫掃',
    enrageAtHealth: 90, enragedAttackIntervalMs: 4_000,
    specialDamage: 20, specialChargeMs: 2_000, normalAttacksBeforeSpecial: 2,
  },
];

export const ENCOUNTER_REWARDS = [10, 10, 15, 15, 25] as const;
