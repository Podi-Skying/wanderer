"""Sprint 2 地形機關、競技場石柱、落石陰影、各夜石門的切圖與後製（美術總監 sprint3-art-round2.md 第一部分）。

用法：python3 godot/tools/cut_sprint2_terrain.py <原圖資料夾 qianye/art/incoming/sprint2> [godot 資料夾=godot]

- 去背：和 key_background.py／split_sheet.py 同一套（取圖邊中位數當背景灰、從圖邊和大塊平灰往外長、
  柔邊用反混色把灰色溢色去掉）。
- 半透明的東西（落石陰影、地形粒子）：用「最小 alpha 反混色」還原，不會留灰邊。
- 輸出：
  assets/environment/gate/  arena_pillar、gate_desert(_lit)、gate_sandgate(_lit)、gate_well(_lit)、gate_library(_lit)＋gate.json
  assets/fx/                rock_shadow_1–3、terrain_sand_1–3、terrain_ripple_1–3＋fx.json
  assets/environment/mechanisms/  crack_wall_tall、lotus_block_tall、hook_ring、hook_chain、hook_tip、ink_pool、quicksand_wide＋mechanisms.json
- 10 鏡市門、13 未眠宮門退回重畫（R10、R13），不切。
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

SRC = sys.argv[1]
GODOT = sys.argv[2] if len(sys.argv) > 2 else "godot"
GATE_DIR = os.path.join(GODOT, "assets/environment/gate")
FX_DIR = os.path.join(GODOT, "assets/fx")
MECH_DIR = os.path.join(GODOT, "assets/environment/mechanisms")
PAD = 24          # 四邊透明邊（規定至少 16）
LO, HI = 14.0, 34.0


def load(name):
    return np.asarray(Image.open(os.path.join(SRC, name)).convert("RGB")).astype(np.float32)


def bg_of(im):
    edge = np.concatenate([im[:4].reshape(-1, 3), im[-4:].reshape(-1, 3), im[:, :4].reshape(-1, 3), im[:, -4:].reshape(-1, 3)])
    return np.median(edge, axis=0)


def key(im, seed_thr=8.0, min_area=100, bg=None):
    """key_background.py 的去背：回傳 RGBA float（0–255）。被圍住的平灰塊門檻降到 100 px（塔窗、鏈環、藤蔓縫裡的灰）"""
    if bg is None:
        bg = bg_of(im)
    dist = np.sqrt(((im - bg) ** 2).sum(-1))
    flat = dist < seed_thr
    lab, n = ndimage.label(flat)
    sizes = ndimage.sum(flat, lab, range(1, n + 1))
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    keep = [i + 1 for i, s in enumerate(sizes) if s >= min_area or (i + 1) in border]
    region = ndimage.binary_propagation(np.isin(lab, keep), mask=dist <= HI)
    alpha = np.ones(im.shape[:2], np.float32)
    ramp = np.clip((dist - LO) / (HI - LO), 0, 1)
    alpha[region] = ramp[region]
    a3 = alpha[..., None]
    rgb = np.where(a3 < 1, np.clip((im - bg * (1 - a3)) / np.maximum(a3, 1e-3), 0, 255), im)
    return np.dstack([rgb, alpha * 255])


def unmix(im, noise=0.05, bg=None):
    """最小 alpha 反混色：每個像素找最小的 alpha，讓「前景色 × alpha ＋ 背景灰 ×（1 − alpha）」等於原色（前景在 0–255 內）。
    背景雜訊（±14 灰階）以下當全透明。給半透明的陰影、沙霧、水紋用。"""
    if bg is None:
        bg = bg_of(im)
    dark = (bg - im) / np.maximum(bg, 1)            # 比背景暗：前景最暗是 0
    light = (im - bg) / np.maximum(255 - bg, 1)     # 比背景亮：前景最亮是 255
    a = np.clip(np.maximum(dark, light).max(-1), 0, 1)
    a = np.clip((a - noise) / (1 - noise), 0, 1)
    a3 = a[..., None]
    rgb = np.where(a3 > 1e-3, np.clip((im - bg * (1 - a3)) / np.maximum(a3, 1e-3), 0, 255), 0)
    return np.dstack([rgb, a * 255])


def crop_pad(rgba, pad=PAD, box=None):
    """裁到不透明範圍（alpha > 2），四邊補 pad 透明。回傳 (圖, 原圖上的左上角)"""
    if box is None:
        ys, xs = np.nonzero(rgba[..., 3] > 2)
        box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    x0, y0, x1, y1 = box
    out = np.zeros((y1 - y0 + 2 * pad, x1 - x0 + 2 * pad, 4), np.float32)
    out[pad:pad + y1 - y0, pad:pad + x1 - x0] = rgba[y0:y1, x0:x1]
    return out, (x0 - pad, y0 - pad)


def save(rgba, path):
    rgba = rgba.copy()
    rgba[rgba[..., 3] <= 0.5] = 0   # 全透明的地方顏色清成 0，縮圖時不會滲出灰色
    Image.fromarray(np.clip(rgba + 0.5, 0, 255).astype(np.uint8), "RGBA").save(path, optimize=True)
    print("  ", path, rgba.shape[1], "x", rgba.shape[0])


def solid_rows(rgba, thr=128):
    return np.nonzero((rgba[..., 3] > thr).any(1))[0]


def stats(rgba):
    m = rgba[..., 3] > 200
    rgb = rgba[..., :3][m] / 255.0
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    return round(float(sat.mean() * 255)), round(float(mx.mean() * 255))


def hsv_scale(rgb, s_k, v_k, mask=None):
    """飽和度 × s_k、亮度（HSV 的 V）× v_k；mask 是 0–1 的權重"""
    rgb = rgb / 255.0
    mx = rgb.max(-1, keepdims=True)
    gray = mx  # 往 V 拉近就是降飽和
    new = gray + (rgb - gray) * s_k
    new = new * v_k
    if mask is not None:
        w = mask[..., None]
        new = rgb * (1 - w) + new * w
    return np.clip(new * 255, 0, 255)


def best_shift(a, b, r=6):
    """b 要位移多少才和 a 對齊（alpha 差最小）"""
    best = None
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = np.abs(a - np.roll(np.roll(b, dy, 0), dx, 1)).mean()
            if best is None or d < best[0]:
                best = (d, dx, dy)
    return best


fx_meta = json.load(open(os.path.join(FX_DIR, "fx.json"), encoding="utf-8"))
gate_meta = json.load(open(os.path.join(GATE_DIR, "gate.json"), encoding="utf-8"))
mech_meta = {}

# ---------- 01 競技場石柱 ----------
print("01 arena-pillar")
im = load("01-arena-pillar.png")
rgba, (ox, oy) = crop_pad(key(im))
rows = solid_rows(rgba)
ground_y = int(rows.max()) + 1
# 底座：最下面 120 px 的不透明範圍
base = rgba[ground_y - 120:ground_y, :, 3] > 128
cols = np.nonzero(base.any(0))[0]
base_l, base_r = int(cols.min()), int(cols.max()) + 1
save(rgba, os.path.join(GATE_DIR, "arena_pillar.png"))
gate_meta["arena_pillar"] = {
    "w": rgba.shape[1], "h": rgba.shape[0],
    "base_center": [round((base_l + base_r) / 2), ground_y], "ground_y": ground_y,
    "inner_edge_x": base_r, "top_y": int(rows.min()),
    "source": "incoming/sprint2/01-arena-pillar.png（Sprint 2 重畫）", "source_box": [ox, oy, ox + rgba.shape[1], oy + rgba.shape[0]],
    "note": "inner_edge_x 是底座右緣（最寬處），對齊競技場牆；藤蔓在左邊（外側）",
}

# ---------- 02 落石陰影 3 格 ----------
print("02 rock-shadow")
im = load("02-rock-shadow.png")
bg = bg_of(im)
for i, (x0, x1) in enumerate([(100, 360), (490, 830), (925, 1460)], 1):
    cell = unmix(im[430:610, x0:x1], noise=0.05, bg=bg)
    if cell[..., 3].max() / 255.0 < 0.35:
        cell[..., 3] = np.clip(cell[..., 3] * 1.4, 0, 255)
    cell, _ = crop_pad(cell, 16)
    name = f"rock_shadow_{i}"
    save(cell, os.path.join(FX_DIR, name + ".png"))
    a = cell[..., 3]
    ys, xs = np.nonzero(a > 40)
    fx_meta[name] = {"w": cell.shape[1], "h": cell.shape[0],
                     "center": [round(float(xs.mean())), round(float(ys.mean()))],
                     "max_alpha": round(float(a.max() / 255.0), 2),
                     "source": f"incoming/sprint2/02-rock-shadow.png 第 {i} 格（x {x0}–{x1}、y 430–610，最小 alpha 反混色）"}

# ---------- 03 直立裂牆 ----------
print("03 crack-wall-tall")
im = load("03-crack-wall-tall.png")
rgba = key(im)
rgb = rgba[..., :3]
hsv_v = rgb.max(-1)
glow = ((rgb[..., 0] - rgb[..., 2]) > 70) & (hsv_v > 170) & (rgba[..., 3] > 128)
w = ndimage.gaussian_filter(ndimage.binary_dilation(glow, iterations=2).astype(np.float32), 1.5)
w = np.clip(np.maximum(w, glow), 0, 1)
rgba[..., :3] = hsv_scale(rgb, 0.8, 0.75, w)
rgba, (ox, oy) = crop_pad(rgba)
rows = solid_rows(rgba)
# 石柱本體：每一列不透明寬度的中位數那一段（藤蔓伸出去的不算）
a = rgba[..., 3] > 128
lefts, rights = [], []
for y in rows:
    xs = np.nonzero(a[y])[0]
    lefts.append(xs.min()); rights.append(xs.max() + 1)
body_l, body_r = int(np.median(lefts)), int(np.median(rights))
save(rgba, os.path.join(MECH_DIR, "crack_wall_tall.png"))
print("   裂縫區最亮", rgb[glow].max(0) if glow.any() else "-", "→", hsv_scale(rgb, 0.8, 0.75, w)[glow].max(0) if glow.any() else "-", stats(rgba))
mech_meta["crack_wall_tall"] = {"w": rgba.shape[1], "h": rgba.shape[0], "top_y": int(rows.min()), "ground_y": int(rows.max()) + 1,
                                "body_x": [body_l, body_r],
                                "source": "incoming/sprint2/03-crack-wall-tall.png，裂縫光亮度 ×0.75、飽和度 ×0.8"}

# ---------- 04 蓮花石台 ----------
print("04 lotus-block-tall")
im = load("04-lotus-block-tall.png")
rgba = key(im)
rgba[1206:, :, 3] = 0   # 裁掉最下面一層底座
rgba, (ox, oy) = crop_pad(rgba)
rows = solid_rows(rgba)
a = rgba[..., 3] > 128
cols = np.nonzero(a.any(0))[0]
save(rgba, os.path.join(MECH_DIR, "lotus_block_tall.png"))
mech_meta["lotus_block_tall"] = {"w": rgba.shape[1], "h": rgba.shape[0], "top_y": int(rows.min()), "ground_y": int(rows.max()) + 1,
                                 "body_x": [int(cols.min()), int(cols.max()) + 1],
                                 "source": "incoming/sprint2/04-lotus-block-tall.png，裁掉 y 1206 以下的底座"}

# ---------- 05 墨鉤：環／鏈段／鉤 ----------
print("05 hook-chain")
im = load("05-hook-chain.png")
full = key(im, min_area=120)   # 鏈環中間圍住的小塊灰也要去掉
# 鏈環接頭（鏈子那一欄最窄的地方）：385（繩結下）、492、604、716、826、940、1048、1162
J_RING, J_TILE0, J_TILE1, J_HOOK = 385, 716, 940, 1162
CHAIN_X = (470, 552)
ring = full.copy()
ring[J_RING:] = 0
ribbon = full[J_RING:J_TILE0].copy()
ribbon[:, CHAIN_X[0]:] = 0           # 布條在鏈子左邊，往下垂到約 y 470，一起留在環這一件
ring[J_RING:J_TILE0] = ribbon
ring_c, (rx, ry) = crop_pad(ring)
a = ring_c[..., 3] > 128
# 環中心：只看鏈子以上（y < 270）、布條以右（x > 410）的環身
ys, xs = np.nonzero(a[:270 - ry, 410 - rx:])
ring_center = [round(float(xs.min() + xs.max()) / 2 + 410 - rx), round(float(ys.min() + ys.max()) / 2)]
save(ring_c, os.path.join(MECH_DIR, "hook_ring.png"))
mech_meta["hook_ring"] = {"w": ring_c.shape[1], "h": ring_c.shape[0], "ring_center": ring_center,
                          "chain_x": round((CHAIN_X[0] + CHAIN_X[1]) / 2 - rx), "chain_y": J_RING - ry,
                          "source": "incoming/sprint2/05-hook-chain.png 頂端到第一個鏈環接頭（y 385），布條整條留著"}
tile = full[J_TILE0:J_TILE1, CHAIN_X[0] - 8:CHAIN_X[1] + 8].copy()
save(tile, os.path.join(MECH_DIR, "hook_chain.png"))
mech_meta["hook_chain"] = {"w": tile.shape[1], "h": tile.shape[0], "chain_x": round(tile.shape[1] / 2), "chain_tile": J_TILE1 - J_TILE0,
                           "link": [0, 826 - J_TILE0],
                           "source": "incoming/sprint2/05-hook-chain.png y 716–940（兩節一個週期，上下都切在接頭，可以一直接下去；link 是單獨一節的範圍）",
                           "note": "上下不留透明邊：要接起來用"}
hook = full.copy()
hook[:J_HOOK] = 0
hook_c, (hx, hy) = crop_pad(hook)
save(hook_c, os.path.join(MECH_DIR, "hook_tip.png"))
mech_meta["hook_tip"] = {"w": hook_c.shape[1], "h": hook_c.shape[0], "chain_x": round((CHAIN_X[0] + CHAIN_X[1]) / 2 - hx), "chain_y": J_HOOK - hy,
                         "bottom_y": int(solid_rows(hook_c, 40).max()) + 1,
                         "source": "incoming/sprint2/05-hook-chain.png 最後一個接頭（y 1162）以下：一節鏈、鐵箍、鉤和墨滴"}

# ---------- 06 寬版墨池 ----------
print("06 ink-pool-wide")
im = load("06-ink-pool-wide.png")
rgba = key(im)
SURFACE_Y, FLOOR_Y, WATER_X = 302, 565, (280, 1705)
# 池底石頭的縫（量 y 585–600 的亮度凹處）；兩刀都落在縫上、相距約 380，挑兩邊水最像的一組
gaps = [(580, 990), (710, 1105), (840, 1240), (990, 1370)]
def seam_cost(x1, x2):
    return float(np.abs(rgba[SURFACE_Y:FLOOR_Y, x1 - 20:x1 + 20, :3] - rgba[SURFACE_Y:FLOOR_Y, x2 - 20:x2 + 20, :3]).mean())
x1, x2 = min(gaps, key=lambda g: seam_cost(*g))
print("   切掉 x", x1, "–", x2, "（寬", x2 - x1, "），接縫差", round(seam_cost(x1, x2), 1))
F = 20
left, right = rgba[:, :x1 - F], rgba[:, x2 + F:]
t = np.linspace(0, 1, 2 * F)[None, :, None]
mid = rgba[:, x1 - F:x1 + F] * (1 - t) + rgba[:, x2 - F:x2 + F] * t
pool = np.concatenate([left, mid, right], 1)
cut = x2 - x1
wx = (WATER_X[0], WATER_X[1] - cut)
# 石頭（兩岸和池底石頭，水以外的部分）壓暗到第六、七夜地面石塊那一級；水不動
rgb = pool[..., :3]
sat = (rgb.max(-1) - rgb.min(-1)) / np.maximum(rgb.max(-1), 1)
water = (rgb[..., 2] >= rgb[..., 0] + 2) & (rgb.max(-1) < 150) & (sat > 0.12)
water[:SURFACE_Y - 2] = False
cols = np.arange(pool.shape[1])
in_basin = (cols > wx[0] + 25) & (cols < wx[1] - 25)
water[SURFACE_Y:FLOOR_Y - 20, :] |= in_basin[None, :]
stone = ndimage.gaussian_filter((~water).astype(np.float32), 2.0)
k = np.array([0.72, 0.74, 0.78])
pool[..., :3] = rgb * (1 - stone[..., None]) + rgb * k * stone[..., None]
# 兩岸只留靠水的 BANK_KEEP 寬，外側 BANK_FEATHER 淡出（整條岸 230 px 縮完約 143 px，會壓到第六夜燈臺、第七夜敵人，
# 總監規則：物件至少隔 40 px）。顯示時約 70 px 實岸＋19 px 淡出
BANK_KEEP, BANK_FEATHER = 112, 30
ramp = np.ones(pool.shape[1], np.float32)
for c in range(pool.shape[1]):
    out = max(wx[0] - BANK_KEEP - c, c - (wx[1] + BANK_KEEP))
    if out > 0:
        ramp[c] = max(0.0, 1.0 - out / BANK_FEATHER)
pool[..., 3] *= ramp[None, :]
pool_c, (px, py) = crop_pad(pool)
save(pool_c, os.path.join(MECH_DIR, "ink_pool.png"))
mech_meta["ink_pool"] = {"w": pool_c.shape[1], "h": pool_c.shape[0], "surface_y": SURFACE_Y - py, "floor_y": FLOOR_Y - py,
                         "water_x": [wx[0] - px, wx[1] - px], "bank_top_y": int(solid_rows(pool_c).min()),
                         "source": f"incoming/sprint2/06-ink-pool-wide.png，切掉水中段 x {x1}–{x2}（接縫 40 px 交叉淡化，兩刀都在池底石縫），石頭乘 (0.72, 0.74, 0.78)，兩岸只留靠水 112 px＋30 px 淡出"}

# ---------- 07 地形粒子 ----------
print("07 terrain-particles")
im = load("07-terrain-particles.png")
bg = bg_of(im)
names = ["terrain_sand_1", "terrain_sand_2", "terrain_sand_3", "terrain_ripple_1", "terrain_ripple_2", "terrain_ripple_3"]
for k, name in enumerate(names):
    r, c = divmod(k, 3)
    cell = unmix(im[r * 512:(r + 1) * 512, c * 512:(c + 1) * 512], noise=0.06, bg=bg)
    if k >= 3:
        rgb = cell[..., :3] * np.array([0.55, 0.68, 0.75])
        mean = rgb[cell[..., 3] > 60].mean(0) if (cell[..., 3] > 60).any() else rgb.mean((0, 1))
        rgb = (rgb - mean) * 1.15 + mean
        cell[..., :3] = np.clip(rgb, 0, 255)
    if k == 5:
        cell[..., 3] *= 0.7
    cell, _ = crop_pad(cell, 16)
    save(cell, os.path.join(FX_DIR, name + ".png"))
    ys, xs = np.nonzero(cell[..., 3] > 40)
    fx_meta[name] = {"w": cell.shape[1], "h": cell.shape[0], "center": [round(float(xs.mean())), round(float(ys.mean()))],
                     "base_center": [round(float(xs.mean())), int(ys.max()) + 1],
                     "source": f"incoming/sprint2/07-terrain-particles.png 第 {k + 1} 格" + ("，乘墨藍 (0.55, 0.68, 0.75)、對比 +15%" if k >= 3 else "") + ("、alpha ×0.7" if k == 5 else "")}

# ---------- 08 09 11 12 各夜石門 ----------
GATES = [
    ("08-gate-desert.png", "gate_desert", (20, 778), (762, 1520), (100, 900), [0.36, 0.35, 0.36]),
    ("09-gate-sand.png", "gate_sandgate", (0, 768), (768, 1536), (0, 1024), [0.36, 0.34, 0.38]),
    ("11-gate-well.png", "gate_well", (0, 768), (768, 1536), (0, 1024), [0.46, 0.48, 0.54]),
    ("12-gate-library.png", "gate_library", (0, 768), (768, 1536), (0, 1024), [0.48, 0.48, 0.52]),
]
GATE_PATTERN_H = 458.0   # 第一夜石門顯示的圖案高（916 × 0.5）
for src, name, (u0, u1), (l0, l1), (y0, y1), tint in GATES:
    print(src)
    im = load(src)
    bg = bg_of(im)
    unlit = key(im[y0:y1, u0:u1], bg=bg)
    lit = key(im[y0:y1, l0:l1], bg=bg)
    d, dx, dy = best_shift(unlit[..., 3] / 255.0, lit[..., 3] / 255.0)
    lit = np.roll(np.roll(lit, dy, 0), dx, 1)
    both = np.maximum(unlit[..., 3], lit[..., 3])
    ys, xs = np.nonzero(both > 2)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    unlit_c, _ = crop_pad(unlit, PAD, box)
    lit_c, _ = crop_pad(lit, PAD, box)
    a = unlit_c[..., 3] > 128
    rows = np.nonzero(a.any(1))[0]
    cols = np.nonzero(a.any(0))[0]
    ground_y = int(rows.max()) + 1
    pattern_h = ground_y - int(rows.min())
    cx = round((int(cols.min()) + int(cols.max()) + 1) / 2)
    diff = (np.abs(unlit_c[..., :3] - lit_c[..., :3]).max(-1) > 40) & a
    for suffix, img in [("", unlit_c), ("_lit", lit_c)]:
        save(img, os.path.join(GATE_DIR, name + suffix + ".png"))
        gate_meta[name + suffix] = {
            "w": img.shape[1], "h": img.shape[0], "base_center": [cx, ground_y], "ground_y": ground_y,
            "door_seam_x": cx, "top_y": int(rows.min()),
            "scale": round(GATE_PATTERN_H / pattern_h, 3), "tint": tint,
            "source": f"incoming/sprint2/{src} " + ("左格未亮" if suffix == "" else "右格發亮") + f"（窗口 x {(u0, u1) if suffix == '' else (l0, l1)}、y {y0}–{y1}）",
        }
        if suffix == "_lit":
            gate_meta[name + suffix]["note"] = f"和 {name} 同尺寸同對位（位移 dx {dx} dy {dy}，alpha 差 {d:.4f}），只差發光；疊上去用 alpha 淡入"
    print(f"   位移 dx {dx} dy {dy}、alpha 差 {d:.4f}、發光不同的像素 {diff.sum() / a.sum():.3f}、圖案高 {pattern_h}、未亮 {stats(unlit_c)}")

# ---------- 14 寬版流沙 ----------
print("14 quicksand-wide")
im = load("14-quicksand-wide.png")
rgba = key(im)
# 蓋掉兩顆突出沙帶上緣的大石頭：從旁邊同高度的沙面搬過來，橢圓羽化接
for (bx0, by0, bx1, by1), shift in [((150, 415, 312, 508), 170), ((1168, 410, 1306, 492), -150)]:
    h, w = by1 - by0, bx1 - bx0
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt(((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2)
    m = np.clip((1.0 - d) / 0.25, 0, 1)[..., None]
    src = rgba[by0:by1, bx0 + shift:bx1 + shift].copy()
    rgba[by0:by1, bx0:bx1] = rgba[by0:by1, bx0:bx1] * (1 - m) + src * m
rgba[..., :3] = hsv_scale(rgba[..., :3], 0.75, 0.78)
qs_c, (qx, qy) = crop_pad(rgba)
a = qs_c[..., 3] > 128
c0, c1 = int(qs_c.shape[1] * 0.2), int(qs_c.shape[1] * 0.8)
tops = [np.nonzero(a[:, x])[0].min() for x in range(c0, c1) if a[:, x].any()]
bots = [np.nonzero(a[:, x])[0].max() for x in range(c0, c1) if a[:, x].any()]
save(qs_c, os.path.join(MECH_DIR, "quicksand_wide.png"))
print("   ", stats(qs_c))
mech_meta["quicksand_wide"] = {"w": qs_c.shape[1], "h": qs_c.shape[0], "top_y": int(np.median(tops)),
                               "mid_y": int(np.median([(t + b) / 2 for t, b in zip(tops, bots)])),
                               "band_x": [int(np.nonzero(a.any(0))[0].min()), int(np.nonzero(a.any(0))[0].max()) + 1],
                               "source": "incoming/sprint2/14-quicksand-wide.png，蓋掉兩顆大石頭、飽和度 ×0.75、亮度 ×0.78"}

json.dump(fx_meta, open(os.path.join(FX_DIR, "fx.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=lambda o: o.item())
json.dump(gate_meta, open(os.path.join(GATE_DIR, "gate.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=lambda o: o.item())
json.dump(mech_meta, open(os.path.join(MECH_DIR, "mechanisms.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=lambda o: o.item())
