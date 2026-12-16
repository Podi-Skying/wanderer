import { describe, expect, it } from 'vitest';
import { balanceTable, comboDps } from './balance';

describe('balance sheet', () => {
  const table = balanceTable();

  it('prints the table for the pipeline doc', () => {
    console.table(table);
    expect(table).toHaveLength(7);
    expect(comboDps()).toBeGreaterThan(30);
  });

  it('keeps boss fights between half a minute and two minutes, longer each night', () => {
    table.forEach((row) => {
      expect(row.estimatedFightSeconds, row.boss).toBeGreaterThanOrEqual(30);
      expect(row.estimatedFightSeconds, row.boss).toBeLessThanOrEqual(120);
    });
    table.slice(1).forEach((row, i) => expect(row.estimatedFightSeconds).toBeGreaterThanOrEqual(table[i].estimatedFightSeconds));
  });

  it('lets an un-upgraded cat take at least 4 boss hits early and 3 at the end of a fight', () => {
    table.forEach((row) => {
      expect(row.hitsToFallPhaseOne, row.boss).toBeGreaterThanOrEqual(4);
      expect(row.hitsToFallPhaseThree, row.boss).toBeGreaterThanOrEqual(3);
    });
  });

  it('makes the first boss the gentlest teacher', () => {
    const [first, ...rest] = table;
    expect(first.shortestTelegraphMs).toBeGreaterThanOrEqual(450);
    expect(first.hitsToFallPhaseThree).toBeGreaterThanOrEqual(5);
    rest.forEach((row) => expect(first.hitsToFallPhaseThree).toBeGreaterThanOrEqual(row.hitsToFallPhaseThree));
  });

  it('gives every boss attack a readable warning and keeps regular enemies forgiving', () => {
    table.forEach((row) => {
      expect(row.shortestTelegraphMs, row.boss).toBeGreaterThanOrEqual(400);
      expect(row.enemyHitsToFall, `night ${row.night}`).toBeGreaterThanOrEqual(5);
    });
  });
});
