"""把 ChatGPT 畫的「零件組」整張圖去背後切成一個個零件。
用法：python3 godot/tools/split_sheet.py <整張圖.png> <輸出資料夾> <檔名前綴> [最小面積=4000] [合併距離=12]
輸出：<前綴>_1.png、<前綴>_2.png…（由上到下、由左到右排），加上 <前綴>.json 記每張的寬高和底部中心。
背景要是平的灰色（#808080 左右），細部的去背規則和 key_background.py 一樣。"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

src, out_dir, prefix = sys.argv[1], sys.argv[2], sys.argv[3]
min_area = int(sys.argv[4]) if len(sys.argv) > 4 else 4000
merge_px = int(sys.argv[5]) if len(sys.argv) > 5 else 12
im = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
h, w, _ = im.shape
edge = np.concatenate([im[:4].reshape(-1, 3), im[-4:].reshape(-1, 3), im[:, :4].reshape(-1, 3), im[:, -4:].reshape(-1, 3)])
bg = np.median(edge, axis=0)
dist = np.sqrt(((im - bg) ** 2).sum(-1))
lo, hi = 14.0, 34.0
flat = dist < 8
lab, n = ndimage.label(flat)
sizes = ndimage.sum(flat, lab, range(1, n + 1))
border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
keep = [i + 1 for i, s in enumerate(sizes) if s >= 800 or (i + 1) in border]
region = ndimage.binary_propagation(np.isin(lab, keep), mask=dist <= hi)
alpha = np.ones((h, w), np.float32)
ramp = np.clip((dist - lo) / (hi - lo), 0, 1)
alpha[region] = ramp[region]
a3 = alpha[..., None]
rgb = np.where(a3 < 1, np.clip((im - bg * (1 - a3)) / np.maximum(a3, 1e-3), 0, 255), im)
rgba = np.dstack([rgb, alpha * 255]).astype(np.uint8)
# 零件：不透明處稍微膨脹後的連通塊，太小的當雜點丟掉
solid = alpha > 0.5
pieces_lab, count = ndimage.label(ndimage.binary_dilation(solid, iterations=merge_px))
boxes = []
for i, sl in enumerate(ndimage.find_objects(pieces_lab)):
    mask = (pieces_lab[sl] == i + 1) & solid[sl]
    if mask.sum() < min_area:
        continue
    boxes.append((sl, i + 1))
# 由上到下分列（中心 y 差不到一個零件高的一半算同一列），列內由左到右
boxes.sort(key=lambda b: (b[0][0].start + b[0][0].stop) / 2)
rows, row = [], []
for b in boxes:
    if row and (b[0][0].start + b[0][0].stop) / 2 - (row[0][0][0].start + row[0][0][0].stop) / 2 > (row[0][0][0].stop - row[0][0][0].start) / 2:
        rows.append(row)
        row = []
    row.append(b)
if row:
    rows.append(row)
ordered = [b for r in rows for b in sorted(r, key=lambda b: b[0][1].start)]
os.makedirs(out_dir, exist_ok=True)
meta = {}
for k, (sl, label) in enumerate(ordered, 1):
    piece = rgba[sl].copy()
    piece[..., 3] = np.where(pieces_lab[sl] == label, piece[..., 3], 0)
    img = Image.fromarray(piece, "RGBA")
    img = img.crop(img.getbbox())
    name = f"{prefix}_{k}"
    img.save(os.path.join(out_dir, name + ".png"))
    meta[name] = {"w": img.width, "h": img.height, "row": next(i for i, r in enumerate(rows) if any(x[1] == label for x in r))}
with open(os.path.join(out_dir, prefix + ".json"), "w", encoding="utf-8") as f:
    json.dump(meta, f, ensure_ascii=False, indent=1)
print(f"背景色 {bg}，切出 {len(meta)} 個零件，分 {len(rows)} 列")
