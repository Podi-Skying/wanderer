/**
 * 每一夜的環境底音：兩個很輕的長音加上風聲，全部現場合成、原創。
 * 調性依夜晚不同：霧林低沉、沙城溫暖、星井明亮、未眠宮不安。
 */
export interface AmbienceDefinition {
  /** 兩個長音的頻率 */
  drones: readonly [number, number];
  /** 風聲的濾波中心頻率 */
  windHz: number;
  gain: number;
}

export const NIGHT_AMBIENCE: readonly AmbienceDefinition[] = [
  { drones: [55, 82.4], windHz: 420, gain: 0.05 }, // 霧林石門
  { drones: [61.7, 92.5], windHz: 700, gain: 0.045 }, // 流沙古道
  { drones: [58.3, 87.3], windHz: 560, gain: 0.045 }, // 沉沙門
  { drones: [65.4, 98], windHz: 900, gain: 0.04 }, // 鏡市
  { drones: [73.4, 110], windHz: 1_200, gain: 0.04 }, // 星井
  { drones: [49, 73.4], windHz: 360, gain: 0.05 }, // 墨塔書院
  { drones: [46.2, 69.3], windHz: 300, gain: 0.055 }, // 未眠宮
];

export function ambienceFor(nightIndex: number) {
  return NIGHT_AMBIENCE[Math.max(0, Math.min(NIGHT_AMBIENCE.length - 1, nightIndex))];
}

export interface AmbienceHandle {
  /** 頭目戰時把底音壓低、風聲調緊 */
  setTension(tense: boolean): void;
  stop(): void;
}

export function startAmbience(context: AudioContext | null | undefined, destination: AudioNode | null | undefined, def: AmbienceDefinition): AmbienceHandle | null {
  if (!context || !destination || context.state === 'closed') return null;
  const now = context.currentTime;
  const master = context.createGain();
  master.gain.setValueAtTime(0.0001, now);
  master.gain.exponentialRampToValueAtTime(def.gain, now + 3);
  master.connect(destination);

  const oscillators = def.drones.map((freq, index) => {
    const osc = context.createOscillator();
    osc.type = index === 0 ? 'sine' : 'triangle';
    osc.frequency.value = freq;
    const level = context.createGain();
    level.gain.value = index === 0 ? 0.7 : 0.25;
    // 慢慢起伏，不會像一直按住的琴鍵
    const lfo = context.createOscillator();
    lfo.frequency.value = 0.07 + index * 0.05;
    const depth = context.createGain();
    depth.gain.value = index === 0 ? 0.25 : 0.12;
    lfo.connect(depth).connect(level.gain);
    osc.connect(level).connect(master);
    osc.start(now);
    lfo.start(now);
    return [osc, lfo];
  }).flat();

  const buffer = context.createBuffer(1, context.sampleRate * 2, context.sampleRate);
  const data = buffer.getChannelData(0);
  let last = 0;
  for (let i = 0; i < data.length; i += 1) {
    last = (last + (Math.random() * 2 - 1) * 0.02) * 0.995;
    data[i] = last * 8;
  }
  const wind = context.createBufferSource();
  wind.buffer = buffer;
  wind.loop = true;
  const filter = context.createBiquadFilter();
  filter.type = 'bandpass';
  filter.frequency.value = def.windHz;
  filter.Q.value = 0.8;
  const windLevel = context.createGain();
  windLevel.gain.value = 0.5;
  wind.connect(filter).connect(windLevel).connect(master);
  wind.start(now);

  let stopped = false;
  return {
    setTension(tense: boolean) {
      if (stopped) return;
      const t = context.currentTime;
      filter.frequency.setTargetAtTime(tense ? def.windHz * 1.8 : def.windHz, t, 0.8);
      windLevel.gain.setTargetAtTime(tense ? 0.8 : 0.5, t, 0.8);
    },
    stop() {
      if (stopped) return;
      stopped = true;
      const t = context.currentTime;
      master.gain.cancelScheduledValues(t);
      master.gain.setTargetAtTime(0.0001, t, 0.25);
      [...oscillators, wind].forEach((node) => node.stop(t + 1.2));
      setTimeout(() => master.disconnect(), 1_400);
    },
  };
}
