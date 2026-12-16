import { describe, expect, it } from 'vitest';
import { CAT_CLIPS, CAT_RIG, mixPoses, rigHeightPx, sampleClip, solveRig } from './catRig';
import atlas from '../../../public/assets/characters/white-cat-wanderer/rig/cat-parts.json';

describe('white cat rig', () => {
  it('has every part it draws in the atlas', () => {
    const frames = Object.keys((atlas as { frames: Record<string, unknown> }).frames);
    CAT_RIG.bones.forEach((bone) => expect(frames).toContain(bone.part));
    expect(new Set(CAT_RIG.drawOrder)).toEqual(new Set(CAT_RIG.bones.map((bone) => bone.name)));
  });

  it('lists parents before children', () => {
    const seen = new Set<string>();
    CAT_RIG.bones.forEach((bone) => {
      if (bone.parent) expect(seen.has(bone.parent)).toBe(true);
      seen.add(bone.name);
    });
  });

  it('has every clip the game asks for, with keys from 0 to 1', () => {
    CAT_CLIPS.forEach((name) => {
      const clip = CAT_RIG.clips[name];
      expect(clip, name).toBeDefined();
      expect(clip.keys[0].t).toBe(0);
      expect(clip.keys[clip.keys.length - 1].t).toBe(1);
      clip.keys.forEach((key) => Object.keys(key.r ?? {}).forEach((bone) =>
        expect(CAT_RIG.bones.some((b) => b.name === bone), `${name}:${bone}`).toBe(true)));
    });
  });

  it('loops seamlessly where a clip loops', () => {
    CAT_CLIPS.filter((name) => CAT_RIG.clips[name].loop).forEach((name) => {
      const start = sampleClip(CAT_RIG, name, 0);
      const end = sampleClip(CAT_RIG, name, 0.9999);
      Object.keys(start.r).forEach((bone) => expect(end.r[bone]).toBeCloseTo(start.r[bone], 1));
    });
  });

  it('stands about as tall as the old sprite and keeps the feet on the ground', () => {
    const height = rigHeightPx(CAT_RIG);
    expect(height).toBeGreaterThan(95);
    expect(height).toBeLessThan(125);
    const world = solveRig(CAT_RIG, sampleClip(CAT_RIG, 'idle', 0));
    const boot = world.bootF;
    const sole = boot.y + (CAT_RIG.parts.bootA[1] - CAT_RIG.bones.find((b) => b.name === 'bootF')!.pivot[1]) * boot.scale;
    expect(Math.abs(sole) * CAT_RIG.scale).toBeLessThan(6);
  });

  it('blends between poses', () => {
    const mixed = mixPoses({ x: 0, y: 0, r: { head: 10 } }, { x: 0, y: 4, r: { head: 20, tail: 8 } }, 0.5);
    expect(mixed.r.head).toBe(15);
    expect(mixed.r.tail).toBe(4);
    expect(mixed.y).toBe(2);
  });
});
