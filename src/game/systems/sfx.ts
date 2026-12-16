/**
 * 原創合成音效：不用任何音檔，全部用 Web Audio 現場合成。
 * 每個音效是幾層「音」：一個振盪器或一段雜訊，音高從 from 滑到 to，音量快起慢收。
 */
export type SfxId =
  | 'jump' | 'dash' | 'swing' | 'hit' | 'finisher' | 'shellBreak' | 'hurt' | 'fall'
  | 'lamp' | 'sand' | 'shard' | 'recover' | 'telegraph' | 'slam' | 'rock' | 'mist'
  | 'charge' | 'volley' | 'bossDown' | 'ability' | 'wallBreak' | 'zip' | 'splash' | 'menu';

export interface SfxLayer {
  wave: OscillatorType | 'noise';
  from: number;
  to: number;
  ms: number;
  gain: number;
  delayMs?: number;
  /** 雜訊用的帶通濾波中心頻率 */
  filterHz?: number;
}

const tone = (wave: OscillatorType, from: number, to: number, ms: number, gain: number, delayMs = 0): SfxLayer =>
  ({ wave, from, to, ms, gain, delayMs });
const noise = (filterHz: number, ms: number, gain: number, delayMs = 0, to = filterHz): SfxLayer =>
  ({ wave: 'noise', from: filterHz, to, ms, gain, delayMs, filterHz });

export const SFX: Record<SfxId, readonly SfxLayer[]> = {
  jump: [tone('triangle', 330, 520, 120, 0.12)],
  dash: [noise(1_800, 160, 0.16, 0, 700)],
  swing: [noise(2_600, 90, 0.1, 0, 1_200)],
  hit: [tone('square', 220, 110, 70, 0.08), noise(900, 80, 0.14)],
  finisher: [tone('square', 180, 70, 140, 0.1), noise(700, 160, 0.2), tone('sine', 880, 660, 180, 0.05, 30)],
  shellBreak: [noise(3_000, 260, 0.2, 0, 900), tone('triangle', 1_200, 300, 260, 0.08)],
  hurt: [tone('sawtooth', 300, 140, 180, 0.1), noise(500, 120, 0.12)],
  fall: [tone('sine', 440, 110, 900, 0.12)],
  lamp: [tone('sine', 523, 523, 600, 0.08), tone('sine', 784, 784, 700, 0.06, 120), tone('sine', 1_047, 1_047, 800, 0.04, 240)],
  sand: [tone('sine', 1_320, 1_760, 90, 0.05)],
  shard: [tone('triangle', 988, 1_318, 110, 0.06)],
  recover: [tone('sine', 660, 990, 260, 0.07), tone('sine', 990, 1_320, 300, 0.05, 140)],
  telegraph: [tone('sine', 110, 150, 380, 0.1)],
  slam: [tone('sine', 90, 40, 420, 0.25), noise(240, 380, 0.22)],
  rock: [noise(400, 220, 0.16), tone('sine', 120, 60, 200, 0.1)],
  mist: [noise(600, 700, 0.12, 0, 1_400)],
  charge: [noise(300, 500, 0.18, 0, 800), tone('sawtooth', 70, 110, 460, 0.06)],
  volley: [tone('triangle', 700, 300, 160, 0.06)],
  bossDown: [tone('sine', 196, 98, 1_600, 0.18), noise(260, 1_400, 0.16), tone('sine', 392, 392, 1_800, 0.05, 900)],
  ability: [tone('sine', 523, 523, 500, 0.06), tone('sine', 659, 659, 500, 0.06, 160), tone('sine', 784, 784, 700, 0.06, 320), tone('sine', 1_047, 1_047, 900, 0.05, 480)],
  wallBreak: [noise(500, 360, 0.24), tone('square', 150, 60, 260, 0.08)],
  zip: [tone('triangle', 300, 1_100, 200, 0.07), noise(2_000, 160, 0.06)],
  splash: [noise(1_200, 300, 0.16, 0, 400)],
  menu: [tone('sine', 660, 660, 90, 0.05)],
};

export const SFX_MUTE_KEY = 'thousand-nights-sfx-muted-v1';

export function sfxLength(id: SfxId) {
  return Math.max(...SFX[id].map((layer) => (layer.delayMs ?? 0) + layer.ms));
}

let noiseBuffer: AudioBuffer | null = null;

function noiseFor(context: BaseAudioContext) {
  if (noiseBuffer && noiseBuffer.sampleRate === context.sampleRate) return noiseBuffer;
  const buffer = context.createBuffer(1, Math.floor(context.sampleRate * 1.5), context.sampleRate);
  const data = buffer.getChannelData(0);
  for (let i = 0; i < data.length; i += 1) data[i] = Math.random() * 2 - 1;
  noiseBuffer = buffer;
  return buffer;
}

/** 在 Web Audio 上播放一個音效；沒有 Web Audio 或靜音時什麼也不做 */
export function playSfx(context: AudioContext | null | undefined, destination: AudioNode | null | undefined, id: SfxId, volume = 1) {
  if (!context || !destination || context.state === 'closed' || volume <= 0) return;
  const start = context.currentTime + 0.005;
  SFX[id].forEach((layer) => {
    const t0 = start + (layer.delayMs ?? 0) / 1_000;
    const t1 = t0 + layer.ms / 1_000;
    const amp = context.createGain();
    amp.gain.setValueAtTime(0.0001, t0);
    amp.gain.exponentialRampToValueAtTime(Math.max(0.0002, layer.gain * volume), t0 + Math.min(0.012, layer.ms / 4_000));
    amp.gain.exponentialRampToValueAtTime(0.0001, t1);
    amp.connect(destination);
    if (layer.wave === 'noise') {
      const source = context.createBufferSource();
      source.buffer = noiseFor(context);
      const filter = context.createBiquadFilter();
      filter.type = 'bandpass';
      filter.Q.value = 1.4;
      filter.frequency.setValueAtTime(layer.from, t0);
      filter.frequency.exponentialRampToValueAtTime(Math.max(20, layer.to), t1);
      source.connect(filter).connect(amp);
      source.start(t0);
      source.stop(t1 + 0.02);
    } else {
      const osc = context.createOscillator();
      osc.type = layer.wave;
      osc.frequency.setValueAtTime(layer.from, t0);
      osc.frequency.exponentialRampToValueAtTime(Math.max(20, layer.to), t1);
      osc.connect(amp);
      osc.start(t0);
      osc.stop(t1 + 0.02);
    }
  });
}

export function loadSfxMuted(storage: Storage | undefined = typeof localStorage === 'undefined' ? undefined : localStorage) {
  try {
    return storage?.getItem(SFX_MUTE_KEY) === '1';
  } catch {
    return false;
  }
}

export function saveSfxMuted(muted: boolean, storage: Storage | undefined = typeof localStorage === 'undefined' ? undefined : localStorage) {
  try {
    storage?.setItem(SFX_MUTE_KEY, muted ? '1' : '0');
  } catch {
    // 無法存設定時照樣切換，只是下次不記得
  }
}
