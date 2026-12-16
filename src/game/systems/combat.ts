/** 舊版回合制牌組留下的卡片資料：七夜版不再打牌，只為了讀得懂舊存檔裡的 deck 欄位 */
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
