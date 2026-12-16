import { describe, expect, it } from 'vitest';
import { COMBAT_FEEL } from './actionTuning';
import { abilitiesBefore, NIGHTS, type NightDefinition } from './nights';
import { maxGapPx, maxRisePx, type MovementKit } from '../systems/traversal';

/** 單純跳躍跨得過的平台間距 */
const PLATFORM_HOP = maxGapPx({ airDash: false, doubleJump: false });

function kitFor(night: NightDefinition): MovementKit {
  const owned = abilitiesBefore(night.index);
  return { airDash: owned.includes('mistStep'), doubleJump: owned.includes('paperKite') };
}

function gaps(night: NightDefinition) {
  return night.ground.slice(1).map((segment, i) => ({ from: night.ground[i].to, to: segment.from }));
}

type GapKind = 'jump' | 'veiled' | 'pool' | 'hooks';

function classify(night: NightDefinition, gap: { from: number; to: number }): GapKind {
  if (night.pools.some((pool) => pool.from === gap.from && pool.to === gap.to)) return 'pool';
  if (night.veiled.some((platform) => platform.x > gap.from && platform.x < gap.to)) return 'veiled';
  if (night.hooks.some((hook) => hook.x > gap.from && hook.x < gap.to)) return 'hooks';
  return 'jump';
}

describe('seven nights', () => {
  it('has seven nights in the order of the design document, all on the same ground line', () => {
    expect(NIGHTS.map((night) => night.area)).toEqual(['霧林邊境', '流沙古道', '沉沙門', '鏡市', '星井', '墨塔書院', '未眠宮']);
    NIGHTS.forEach((night, index) => {
      expect(night.index).toBe(index);
      expect(night.groundTop).toBe(600);
    });
  });

  it('gives a new ability every night except the last, each one only once', () => {
    const rewards = NIGHTS.map((night) => night.reward);
    expect(rewards).toEqual(['mistStep', 'sandWalk', 'puppetThrust', 'paperKite', 'starDive', 'inkLine', null]);
  });

  it('keeps the arena at the right end, with the boss, the exit and solid ground inside it', () => {
    NIGHTS.forEach((night) => {
      expect(night.arenaRight).toBe(night.width);
      expect(night.arenaRight - night.arenaLeft).toBeGreaterThanOrEqual(1_200);
      expect(night.bossX).toBeGreaterThan(night.arenaLeft + 300);
      expect(night.exitX).toBeLessThan(night.width);
      const last = night.ground[night.ground.length - 1];
      expect(last.from).toBeLessThanOrEqual(night.arenaLeft - 200);
      expect(last.to).toBe(night.width);
      expect(night.quicksand.every((zone) => zone.to < night.arenaLeft)).toBe(true);
      expect(night.blocks.every((block) => block.x + block.width < night.arenaLeft)).toBe(true);
    });
  });

  it('can be finished with the abilities you have by then', () => {
    NIGHTS.forEach((night) => {
      const kit = kitFor(night);
      const owned = abilitiesBefore(night.index);
      gaps(night).forEach((gap) => {
        const width = gap.to - gap.from;
        const kind = classify(night, gap);
        if (kind === 'jump') expect(width, `${night.id} gap at ${gap.from}`).toBeLessThanOrEqual(maxGapPx(kit));
        if (kind === 'pool') expect(owned, night.id).toContain('starDive');
        if (kind === 'hooks') {
          expect(owned, night.id).toContain('inkLine');
          const stops = [gap.from, ...night.hooks.filter((hook) => hook.x > gap.from && hook.x < gap.to).map((hook) => hook.x), gap.to];
          stops.slice(1).forEach((x, i) => expect(x - stops[i]).toBeLessThanOrEqual(maxGapPx(kit)));
        }
        if (kind === 'veiled') {
          const stops = [gap.from];
          night.veiled.filter((platform) => platform.x > gap.from && platform.x < gap.to)
            .sort((a, b) => a.x - b.x).forEach((platform) => { stops.push(platform.x, platform.x + platform.width); });
          stops.push(gap.to);
          for (let i = 0; i < stops.length; i += 2) expect(stops[i + 1] - stops[i]).toBeLessThanOrEqual(PLATFORM_HOP - 60);
        }
      });
      night.blocks.forEach((block) => {
        if (block.breakable) expect(owned, `${night.id} cracked wall`).toContain('puppetThrust');
        else expect(block.height, `${night.id} block`).toBeLessThanOrEqual(maxRisePx(kit) - 20);
      });
      night.quicksand.filter((zone) => zone.deep).forEach(() => expect(owned, `${night.id} deep sand`).toContain('sandWalk'));
      // 每個平台都要能從地面、或從旁邊較低的平台跳上去
      night.ledges.forEach((ledge) => {
        const fromGround = night.groundTop - ledge.y <= maxRisePx(kit);
        const fromLedge = night.ledges.some((other) => other !== ledge && other.y > ledge.y
          && other.y - ledge.y <= maxRisePx(kit) && Math.abs(other.x - ledge.x) <= 320);
        expect(fromGround || fromLedge, `${night.id} ledge at ${ledge.x}`).toBe(true);
      });
    });
  });

  it('makes each new ability matter: the next night has a spot you cannot pass without it', () => {
    const needs = (night: NightDefinition) => {
      const found = new Set<string>();
      const without = (id: string) => {
        const owned = abilitiesBefore(night.index).filter((ability) => ability !== id);
        return { airDash: owned.includes('mistStep'), doubleJump: owned.includes('paperKite') };
      };
      gaps(night).forEach((gap) => {
        const kind = classify(night, gap);
        const width = gap.to - gap.from;
        if (kind === 'jump' && width > maxGapPx(without('mistStep'))) found.add('mistStep');
        if (kind === 'jump' && width > maxGapPx(without('paperKite'))) found.add('paperKite');
        if (kind === 'pool') found.add('starDive');
        if (kind === 'hooks' && width > maxGapPx(kitFor(night))) found.add('inkLine');
      });
      night.blocks.forEach((block) => {
        if (block.breakable) found.add('puppetThrust');
        else if (block.height > maxRisePx(without('paperKite'))) found.add('paperKite');
      });
      if (night.quicksand.some((zone) => zone.deep)) found.add('sandWalk');
      return found;
    };
    NIGHTS.slice(0, -1).forEach((night) => {
      const next = NIGHTS[night.index + 1];
      expect(needs(next), `${next.id} should need ${night.reward}`).toContain(night.reward);
    });
  });

  it('keeps lamps, hints and enemies on solid ground inside the level', () => {
    NIGHTS.forEach((night) => {
      const onGround = (x: number) => night.ground.some((segment) => x >= segment.from && x <= segment.to);
      expect(night.lamps.length).toBeGreaterThanOrEqual(2);
      night.lamps.forEach((lamp) => {
        expect(onGround(lamp.x), `${night.id} ${lamp.id}`).toBe(true);
        expect(lamp.x).toBeLessThan(night.arenaLeft);
        expect(night.quicksand.some((zone) => lamp.x >= zone.from && lamp.x <= zone.to)).toBe(false);
      });
      night.enemies.forEach((enemy) => {
        expect(onGround(enemy.x), `${night.id} enemy at ${enemy.x}`).toBe(true);
        expect(enemy.homeRight).toBeLessThan(night.arenaLeft);
        // 敵人巡邏範圍不能穿過高台或裂牆
        night.blocks.forEach((block) => {
          const overlaps = enemy.homeRight + 40 > block.x && enemy.homeLeft - 40 < block.x + block.width;
          expect(overlaps, `${night.id} enemy at ${enemy.x} vs block at ${block.x}`).toBe(false);
        });
      });
      night.hints.forEach((hint) => expect(hint.x).toBeLessThan(night.width));
    });
  });

  it('lets every boss telegraph long enough and defines every attack it uses', () => {
    NIGHTS.forEach((night) => {
      const def = night.boss.def;
      def.patterns.flat().forEach((attack) => expect(def.attacks[attack], `${def.id} ${attack}`).toBeDefined());
      Object.values(def.attacks).forEach((spec) => {
        spec?.windupMs.forEach((ms) => expect(ms).toBeGreaterThanOrEqual(COMBAT_FEEL.minimumTelegraphMs));
      });
    });
    // 頭目越後面越強
    const health = NIGHTS.map((night) => night.boss.def.maxHealth);
    health.slice(1).forEach((value, i) => expect(value).toBeGreaterThan(health[i]));
  });
});
