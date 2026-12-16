import Phaser from 'phaser';
import { CAT_RIG, mixPoses, sampleClip, solveRig, type CatClip, type RigPose } from '../systems/catRig';

export const CAT_PARTS_KEY = 'white-cat-parts';
const BACK_TINT = 0xa4a4b2;

/**
 * 白貓的骨架動畫：每個部件一張圖，依 catRig.json 的骨頭關係擺好。
 * 換動作時用 blendMs 從上一個姿勢過渡，不會瞬間跳格。
 */
export class CatRigView {
  readonly container: Phaser.GameObjects.Container;
  private readonly images: Record<string, Phaser.GameObjects.Image> = {};
  private clip: CatClip = 'idle';
  private clipStart = 0;
  private clipMs = CAT_RIG.clips.idle.ms;
  private blendFrom: RigPose | null = null;
  private blendStart = 0;
  private blendMs = 0;
  private lastPose: RigPose = { x: 0, y: 0, r: {} };
  private tinted = false;

  constructor(scene: Phaser.Scene, x: number, y: number) {
    this.container = scene.add.container(x, y);
    CAT_RIG.drawOrder.forEach((name) => {
      const bone = CAT_RIG.bones.find((b) => b.name === name)!;
      const size = CAT_RIG.parts[bone.part];
      const image = scene.add.image(0, 0, CAT_PARTS_KEY, bone.part)
        .setOrigin(bone.pivot[0] / size[0], bone.pivot[1] / size[1]);
      if (bone.back) image.setTint(BACK_TINT);
      this.images[name] = image;
      this.container.add(image);
    });
  }

  static available(scene: Phaser.Scene) {
    return scene.textures.exists(CAT_PARTS_KEY);
  }

  /** 換動作。同一個循環動作重複呼叫不會重來；restart=true 一定重頭播（連擊每一下）。 */
  play(clip: CatClip, now: number, options: { durationMs?: number; blendMs?: number; restart?: boolean } = {}) {
    if (clip === this.clip && !options.restart) return;
    this.blendFrom = this.lastPose;
    this.blendStart = now;
    this.blendMs = options.blendMs ?? 90;
    this.clip = clip;
    this.clipStart = now;
    this.clipMs = options.durationMs ?? CAT_RIG.clips[clip].ms;
  }

  get current() {
    return this.clip;
  }

  update(now: number, x: number, y: number, facing: number, speedScale = 1) {
    const t = ((now - this.clipStart) / this.clipMs) * speedScale;
    let pose = sampleClip(CAT_RIG, this.clip, t);
    if (this.blendFrom && now - this.blendStart < this.blendMs) {
      pose = mixPoses(this.blendFrom, pose, (now - this.blendStart) / this.blendMs);
    } else {
      this.blendFrom = null;
    }
    this.lastPose = pose;
    const world = solveRig(CAT_RIG, pose);
    const k = CAT_RIG.scale;
    const imageScale = CAT_RIG.scale / CAT_RIG.atlasScale;
    CAT_RIG.drawOrder.forEach((name) => {
      const w = world[name];
      this.images[name].setPosition(w.x * k, w.y * k).setRotation(Phaser.Math.DegToRad(w.rotation)).setScale(w.scale * imageScale);
    });
    this.container.setPosition(x, y).setScale(facing < 0 ? -1 : 1, 1);
  }

  setAlpha(alpha: number) {
    this.container.setAlpha(alpha);
  }

  setDepth(depth: number) {
    this.container.setDepth(depth);
    return this;
  }

  /** 受傷時一閃紅 */
  flash(color: number | null) {
    if (color === null) {
      if (!this.tinted) return;
      this.tinted = false;
      CAT_RIG.drawOrder.forEach((name) => {
        const bone = CAT_RIG.bones.find((b) => b.name === name)!;
        if (bone.back) this.images[name].setTint(BACK_TINT); else this.images[name].clearTint();
      });
      return;
    }
    this.tinted = true;
    Object.values(this.images).forEach((image) => image.setTint(color));
  }

  /** 某個骨頭現在在世界上的位置（提燈的光要跟著燈走） */
  boneWorld(name: string) {
    const w = solveRig(CAT_RIG, this.lastPose)[name];
    const k = CAT_RIG.scale;
    const sx = this.container.scaleX;
    return { x: this.container.x + w.x * k * sx, y: this.container.y + w.y * k };
  }

  destroy() {
    this.container.destroy();
  }
}

/** 閃避殘影：把目前的姿勢複製一份，染成燈火色後淡掉 */
export function catRigGhost(scene: Phaser.Scene, view: CatRigView, depth: number) {
  const source = view.container;
  const ghost = scene.add.container(source.x, source.y).setScale(source.scaleX, source.scaleY).setDepth(depth).setAlpha(0.4);
  source.list.forEach((child) => {
    const image = child as Phaser.GameObjects.Image;
    ghost.add(scene.add.image(image.x, image.y, image.texture.key, image.frame.name)
      .setOrigin(image.originX, image.originY).setRotation(image.rotation).setScale(image.scaleX, image.scaleY)
      .setTint(0xf1c66d).setBlendMode(Phaser.BlendModes.ADD));
  });
  scene.tweens.add({ targets: ghost, alpha: 0, duration: 220, onComplete: () => ghost.destroy() });
}
