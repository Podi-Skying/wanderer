/**
 * 白貓骨架動畫的純計算部分：讀 catRig.json，算出每個部件在某個時刻的位置與角度。
 * 部件圖是 Kai 的拆件圖切出來的；座標都用原圖像素，最後乘上 rig.scale 才是畫面像素。
 * 角度一律是「順時針為正」的度數，和 Phaser 一樣。
 */
import rigData from '../data/catRig.json';

export interface RigBone {
  name: string;
  part: string;
  parent: string | null;
  pivot: [number, number];
  at?: [number, number];
  scale?: number;
  back?: boolean;
  /** 吊著的東西（提燈）：角度不跟父骨頭轉，只跟世界的「往下」 */
  hang?: boolean;
}

export interface RigKey {
  t: number;
  x?: number;
  y?: number;
  r?: Record<string, number>;
}

export interface RigClip {
  ms: number;
  loop: boolean;
  keys: RigKey[];
}

export interface RigDefinition {
  scale: number;
  hipHeight: number;
  atlasScale: number;
  parts: Record<string, [number, number]>;
  bones: RigBone[];
  drawOrder: string[];
  clips: Record<string, RigClip>;
}

export const CAT_RIG = rigData as unknown as RigDefinition;

export type CatClip = 'idle' | 'run' | 'jump' | 'fall' | 'dash' | 'attack1' | 'attack2' | 'attack3' | 'cast' | 'hurt';
export const CAT_CLIPS: readonly CatClip[] = ['idle', 'run', 'jump', 'fall', 'dash', 'attack1', 'attack2', 'attack3', 'cast', 'hurt'];

export interface RigPose {
  x: number;
  y: number;
  r: Record<string, number>;
}

export interface BoneWorld {
  x: number;
  y: number;
  /** 度數 */
  rotation: number;
  scale: number;
}

const ease = (u: number) => 0.5 - 0.5 * Math.cos(Math.PI * u);

/** t01：片段裡的進度。循環片段會繞回，一次性的停在最後一格。 */
export function sampleClip(rig: RigDefinition, clip: string, t01: number): RigPose {
  const def = rig.clips[clip];
  if (!def || def.keys.length === 0) return { x: 0, y: 0, r: {} };
  const t = def.loop ? ((t01 % 1) + 1) % 1 : Math.min(1, Math.max(0, t01));
  const keys = def.keys;
  let a = keys[keys.length - 1];
  let b = a;
  let u = 0;
  for (let i = 0; i < keys.length - 1; i += 1) {
    if (t >= keys[i].t && t <= keys[i + 1].t) {
      a = keys[i];
      b = keys[i + 1];
      u = ease((t - a.t) / Math.max(1e-6, b.t - a.t));
      break;
    }
  }
  if (t < keys[0].t) { a = keys[0]; b = keys[0]; u = 0; }
  return mixPoses(
    { x: a.x ?? 0, y: a.y ?? 0, r: a.r ?? {} },
    { x: b.x ?? 0, y: b.y ?? 0, r: b.r ?? {} },
    u,
  );
}

export function mixPoses(a: RigPose, b: RigPose, u: number): RigPose {
  const r: Record<string, number> = {};
  new Set([...Object.keys(a.r), ...Object.keys(b.r)]).forEach((name) => {
    r[name] = (a.r[name] ?? 0) * (1 - u) + (b.r[name] ?? 0) * u;
  });
  return { x: a.x * (1 - u) + b.x * u, y: a.y * (1 - u) + b.y * u, r };
}

/** 骨架的正向運算：腳底中心是 (0,0)，往右是臉朝的方向，y 往下為正。單位是原圖像素。 */
export function solveRig(rig: RigDefinition, pose: RigPose): Record<string, BoneWorld> {
  const world: Record<string, BoneWorld> = {};
  const byName: Record<string, RigBone> = {};
  rig.bones.forEach((bone) => { byName[bone.name] = bone; });
  rig.bones.forEach((bone) => {
    const delta = pose.r[bone.name] ?? 0;
    if (!bone.parent) {
      world[bone.name] = { x: pose.x, y: -rig.hipHeight + pose.y, rotation: delta, scale: bone.scale ?? 1 };
      return;
    }
    const parent = world[bone.parent];
    const parentBone = byName[bone.parent];
    const at = bone.at ?? parentBone.pivot;
    const qx = at[0] - parentBone.pivot[0];
    const qy = at[1] - parentBone.pivot[1];
    const rad = (parent.rotation * Math.PI) / 180;
    const c = Math.cos(rad);
    const s = Math.sin(rad);
    world[bone.name] = {
      x: parent.x + (qx * c - qy * s) * parent.scale,
      y: parent.y + (qx * s + qy * c) * parent.scale,
      rotation: bone.hang ? delta : parent.rotation + delta,
      scale: parent.scale * (bone.scale ?? 1),
    };
  });
  return world;
}

/** 畫面上大約多高（像素），給測試和鏡頭參考 */
export function rigHeightPx(rig: RigDefinition) {
  const world = solveRig(rig, { x: 0, y: 0, r: {} });
  let top = 0;
  rig.bones.forEach((bone) => {
    const w = world[bone.name];
    top = Math.min(top, w.y - bone.pivot[1] * w.scale);
  });
  return -top * rig.scale;
}
