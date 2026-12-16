import sys
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

src, out = sys.argv[1], sys.argv[2]
img = Image.open(src).convert('RGB')
w, h = img.size
work = img.copy()
SENT = (255, 0, 255)
# 從四周邊緣多點灌水，把米色紙底標成洋紅
for x in range(0, w, 24):
    for y in (0, h - 1):
        if work.getpixel((x, y)) != SENT:
            ImageDraw.floodfill(work, (x, y), SENT, thresh=34)
for y in range(0, h, 24):
    for x in (0, w - 1):
        if work.getpixel((x, y)) != SENT:
            ImageDraw.floodfill(work, (x, y), SENT, thresh=34)
# 腿之間被線稿圍住的紙底（這張設定圖的正面與背面）：從指定的點再灌一次
for seed in [tuple(int(v) for v in pair.split(',')) for pair in sys.argv[3:]]:
    if work.getpixel(seed) != SENT:
        ImageDraw.floodfill(work, seed, SENT, thresh=30)
a = np.array(work)
bg = (a[:, :, 0] == 255) & (a[:, :, 1] == 0) & (a[:, :, 2] == 255)
# 腳下的灰色影子：偏灰、低飽和、比紙底暗一點，且貼著背景 → 也去掉
o = np.array(img).astype(int)
sat = o.max(axis=2) - o.min(axis=2)
lum = o.mean(axis=2)
shadow = (sat < 22) & (lum > 120) & (lum < 215)
alpha = np.where(bg | shadow, 0, 255).astype(np.uint8)
# 地上的影子線：腳底那幾列，不夠暗的都不是鞋
rows = np.arange(h)[:, None]
alpha[(rows >= 686) & (rows <= 712) & (lum > 92)] = 0
mask = Image.fromarray(alpha).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
rgba = img.copy()
rgba.putalpha(mask)
rgba.save(out)
print('transparent share', round(float((alpha == 0).mean()), 3))
