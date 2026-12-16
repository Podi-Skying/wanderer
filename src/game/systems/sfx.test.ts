import { describe, expect, it } from 'vitest';
import { loadSfxMuted, saveSfxMuted, SFX, sfxLength, type SfxId } from './sfx';

function memoryStorage(): Storage {
  const map = new Map<string, string>();
  return {
    get length() { return map.size; },
    clear: () => map.clear(),
    getItem: (key) => map.get(key) ?? null,
    key: (index) => [...map.keys()][index] ?? null,
    removeItem: (key) => { map.delete(key); },
    setItem: (key, value) => { map.set(key, value); },
  };
}

describe('synthesised sound effects', () => {
  it('keeps every layer audible but never loud enough to clip when stacked', () => {
    (Object.keys(SFX) as SfxId[]).forEach((id) => {
      const total = SFX[id].reduce((sum, layer) => sum + layer.gain, 0);
      expect(total, id).toBeGreaterThan(0);
      expect(total, id).toBeLessThanOrEqual(0.5);
      SFX[id].forEach((layer) => {
        expect(layer.from).toBeGreaterThan(20);
        expect(layer.to).toBeGreaterThan(20);
        expect(layer.ms).toBeGreaterThan(0);
      });
    });
  });

  it('keeps quick feedback sounds short so they never blur together', () => {
    (['jump', 'swing', 'hit', 'sand', 'shard', 'menu'] as SfxId[]).forEach((id) => expect(sfxLength(id), id).toBeLessThanOrEqual(150));
  });

  it('remembers whether sound is muted', () => {
    const storage = memoryStorage();
    expect(loadSfxMuted(storage)).toBe(false);
    saveSfxMuted(true, storage);
    expect(loadSfxMuted(storage)).toBe(true);
    saveSfxMuted(false, storage);
    expect(loadSfxMuted(storage)).toBe(false);
  });
});
