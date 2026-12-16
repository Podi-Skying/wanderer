import sys
## 素材去背：python3 godot/tools/key_background.py <三視圖.png> <左x> <右x> <輸出.png> 8 800
## 從圖邊和被圍住的大塊平灰色往外長，柔邊去掉灰色溢色。
import numpy as np
from PIL import Image
from scipy import ndimage
src, x0, x1, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
seed_thr, min_area = float(sys.argv[5]), int(sys.argv[6])
im = np.asarray(Image.open(src).convert('RGB')).astype(np.float32)[:, x0:x1]
h, w, _ = im.shape
edge = np.concatenate([im[:4].reshape(-1,3), im[-4:].reshape(-1,3), im[:, :4].reshape(-1,3), im[:, -4:].reshape(-1,3)])
bg = np.median(edge, axis=0)
dist = np.sqrt(((im - bg) ** 2).sum(-1))
lo, hi = 14.0, 34.0
# 種子：碰到圖邊的背景，加上被圍住但面積夠大、顏色很平的背景塊
flat = dist < seed_thr
lab, n = ndimage.label(flat)
sizes = ndimage.sum(flat, lab, range(1, n + 1))
border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
keep = [i + 1 for i, s in enumerate(sizes) if s >= min_area or (i + 1) in border]
seeds = np.isin(lab, keep)
# 從種子往外長到 hi 以內
region = ndimage.binary_propagation(seeds, mask=dist <= hi)
alpha = np.ones((h, w), np.float32)
ramp = np.clip((dist - lo) / (hi - lo), 0, 1)
alpha[region] = ramp[region]
a3 = alpha[..., None]
rgb = np.where(a3 < 1, np.clip((im - bg * (1 - a3)) / np.maximum(a3, 1e-3), 0, 255), im)
img = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), 'RGBA')
bbox = img.getbbox(); img = img.crop(bbox); img.save(out)
print(bg, bbox, img.size, 'enclosed blocks', len([k for k in keep if k not in border]))
